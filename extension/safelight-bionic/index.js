export function activate(api) {
  const h = api.react.createElement;
  const { useState, useEffect } = api.react;

  const protocol = "http" + String.fromCharCode(58, 47, 47);
  const bridgeOrigin = protocol + "127.0.0.1:8766";

  const MAX_BATCH_PHOTOS = 10;
  const PLAN_LIFETIME_MS = 60 * 60 * 1000;
  const autoTonePlans = new Map();

  const TONE_KEYS = [
    "exposure", "contrast", "highlights",
    "shadows", "whites", "blacks"
  ];

  function commandError(code, message) {
    const error = new Error(message);
    error.code = code;
    return error;
  }

  function getSelectedIds() {
    const state = api.stores.useCatalogStore.getState();

    if (!(state.selectedIds instanceof Set)) {
      throw commandError(
        "SELECTION_UNAVAILABLE",
        "SafeLight selection is not available."
      );
    }

    return Array.from(state.selectedIds).sort();
  }

  function getEditMarks(ids) {
    return ids.map(id => [
      id,
      api.catalog.editedAt(id) ?? null
    ]);
  }

  function getLiveDevelopSnapshot(ids) {
    const state = api.stores.useDevelopStore.getState();

    if (!ids.includes(state.photoId)) return null;

    return {
      photoId: state.photoId,
      params: JSON.stringify(state.params),
      paramBag: JSON.stringify(state.paramBag)
    };
  }

  function verifySelection(ids) {
    return JSON.stringify(getSelectedIds()) === JSON.stringify(ids);
  }

  function verifyEditState(plan) {
    return (
      JSON.stringify(getEditMarks(plan.ids)) ===
        JSON.stringify(plan.editMarks) &&
      JSON.stringify(getLiveDevelopSnapshot(plan.ids)) ===
        JSON.stringify(plan.liveDevelopSnapshot)
    );
  }

  function cleanExpiredPlans() {
    const now = Date.now();

    for (const [id, plan] of autoTonePlans) {
      if (plan.expiresAt <= now) autoTonePlans.delete(id);
    }

    while (autoTonePlans.size > 5) {
      autoTonePlans.delete(autoTonePlans.keys().next().value);
    }
  }

  async function previewAutoTone() {
    cleanExpiredPlans();

    const ids = getSelectedIds();

    if (ids.length === 0) {
      throw commandError(
        "NO_SELECTION",
        "Select photos in SafeLight before requesting Auto Tone."
      );
    }

    if (ids.length > MAX_BATCH_PHOTOS) {
      throw commandError(
        "BATCH_LIMIT",
        `Maximum ${MAX_BATCH_PHOTOS} photos per batch. Selected: ${ids.length}.`
      );
    }

    const catalog = api.stores.useCatalogStore.getState();
    const photos = new Map(
      catalog.photos.map(photo => [photo.id, photo])
    );

    const editMarks = getEditMarks(ids);
    const liveDevelopSnapshot = getLiveDevelopSnapshot(ids);
    const previews = [];
    const patches = [];

    for (const id of ids) {
      const photo = photos.get(id);

      if (!photo || typeof photo.filename !== "string") {
        throw commandError(
          "PHOTO_NOT_FOUND",
          "A selected photo is no longer available."
        );
      }

      const values = await api.develop.autoAdjust.forPhoto(
        id,
        { tone: true }
      );

      if (!values) {
        throw commandError(
          "AUTO_TONE_FAILED",
          `Auto Tone could not calculate values for ${photo.filename}. Nothing was applied.`
        );
      }

      const params = {};

      for (const key of TONE_KEYS) {
        if (
          typeof values[key] !== "number" ||
          !Number.isFinite(values[key])
        ) {
          throw commandError(
            "INVALID_RESULT",
            `Invalid ${key} value for ${photo.filename}.`
          );
        }

        params[key] = values[key];
      }

      patches.push({ photoId: id, params });

      previews.push({
        photo_id: id,
        filename: photo.filename,
        proposed: params
      });
    }

    if (
      !verifySelection(ids) ||
      JSON.stringify(getEditMarks(ids)) !== JSON.stringify(editMarks) ||
      JSON.stringify(getLiveDevelopSnapshot(ids)) !==
        JSON.stringify(liveDevelopSnapshot)
    ) {
      throw commandError(
        "STATE_CHANGED",
        "The selection or a photo edit changed during preview. Nothing was applied. Request a new preview."
      );
    }

    if (
      typeof crypto === "undefined" ||
      typeof crypto.randomUUID !== "function"
    ) {
      throw commandError(
        "UUID_UNAVAILABLE",
        "Cannot create a secure preview ID."
      );
    }

    const planId = crypto.randomUUID();
    const lifetime = PLAN_LIFETIME_MS;

    autoTonePlans.set(planId, {
      ids,
      patches,
      editMarks,
      liveDevelopSnapshot,
      expiresAt: Date.now() + lifetime
    });

    cleanExpiredPlans();

    return {
      status: "preview_ready",
      plan_id: planId,
      photo_count: previews.length,
      expires_in_seconds: lifetime / 1000,
      requires_confirmation: true,
      applied: false,
      photos: previews,
      message: "Review the proposed values. No photo has been changed."
    };
  }

  async function applyAutoTone(payload) {
    cleanExpiredPlans();

    const planId = payload?.plan_id;

    if (typeof planId !== "string") {
      throw commandError("INVALID_PLAN_ID", "Preview plan ID is missing.");
    }

    const plan = autoTonePlans.get(planId);

    if (!plan) {
      throw commandError(
        "PREVIEW_NOT_FOUND",
        "Preview is missing or expired. Request a new preview."
      );
    }

    if (plan.expiresAt <= Date.now()) {
      autoTonePlans.delete(planId);
      throw commandError("PREVIEW_EXPIRED", "Preview has expired.");
    }

    if (!verifySelection(plan.ids)) {
      autoTonePlans.delete(planId);
      throw commandError(
        "SELECTION_CHANGED",
        "Photo selection changed. Nothing was applied. Request a new preview."
      );
    }

    if (!verifyEditState(plan)) {
      autoTonePlans.delete(planId);
      throw commandError(
        "PHOTO_EDIT_CHANGED",
        "A photo was edited after preview. Nothing was applied. Request a new preview."
      );
    }

    if (typeof api.catalog.applyParamPatches !== "function") {
      throw commandError(
        "API_UNAVAILABLE",
        "SafeLight applyParamPatches API is unavailable."
      );
    }

    const changed = await api.catalog.applyParamPatches(
      plan.patches,
      "Auto Tone via Bionic"
    );

    autoTonePlans.delete(planId);

    return {
      status: "applied",
      plan_id: planId,
      requested_photo_count: plan.ids.length,
      changed_photo_count: changed,
      undo: "Each changed photo has its own SafeLight history step.",
      message: "Auto Tone was applied successfully."
    };
  }

  // Controls exposed by SafeLight's BASIC develop panel only.
  const BASIC_ADJUSTMENT_RANGES = {
    exposure: { min: -5, max: 5, label: "Exposure", unit: " EV" },
    contrast: { min: -100, max: 100, label: "Contrast", unit: "" },
    highlights: { min: -100, max: 100, label: "Highlights", unit: "" },
    shadows: { min: -100, max: 100, label: "Shadows", unit: "" },
    whites: { min: -100, max: 100, label: "Whites", unit: "" },
    blacks: { min: -100, max: 100, label: "Blacks", unit: "" },
    texture: { min: -100, max: 100, label: "Texture", unit: "" },
    clarity: { min: -100, max: 100, label: "Clarity", unit: "" },
    dehaze: { min: -100, max: 100, label: "Dehaze", unit: "" },
    vibrance: { min: -100, max: 100, label: "Vibrance", unit: "" },
    saturation: { min: -100, max: 100, label: "Saturation", unit: "" }
  };

  async function applyBasicAdjustments(payload) {
    if (!payload || typeof payload !== "object" || Array.isArray(payload) ||
        Object.keys(payload).length !== 2 ||
        !Object.prototype.hasOwnProperty.call(payload, "operation") ||
        !Object.prototype.hasOwnProperty.call(payload, "adjustments")) {
      throw commandError("INVALID_PAYLOAD", "BASIC adjustments require exactly operation and adjustments.");
    }

    const operation = payload.operation;
    const adjustments = payload.adjustments;
    if (operation !== "set" && operation !== "adjust") {
      throw commandError("INVALID_OPERATION", "Operation must be set or adjust.");
    }
    if (!adjustments || typeof adjustments !== "object" || Array.isArray(adjustments)) {
      throw commandError("INVALID_ADJUSTMENTS", "BASIC adjustments must be an object of parameter values.");
    }

    const keys = Object.keys(adjustments);
    if (keys.length === 0 || keys.length > 11) {
      throw commandError("INVALID_ADJUSTMENTS", "Provide between one and eleven BASIC parameter values.");
    }

    const store = api.stores?.useDevelopStore;
    if (!store || typeof store.getState !== "function") {
      throw commandError("API_UNAVAILABLE", "SafeLight Develop store is unavailable.");
    }
    const state = store.getState();
    if (!state || typeof state.photoId !== "string" || !state.photoId) {
      throw commandError("NO_ACTIVE_PHOTO", "Open one photograph in SafeLight Develop first.");
    }
    if (state.editError) {
      throw commandError("EDIT_STATE_ERROR", "SafeLight cannot currently save edits: " + state.editError);
    }
    if (!state.params || typeof state.setParam !== "function" || typeof state.commitEdit !== "function") {
      throw commandError("API_UNAVAILABLE", "SafeLight does not expose the required Develop editing methods.");
    }

    const updates = {};
    const changedKeys = [];
    for (const key of keys) {
      const spec = BASIC_ADJUSTMENT_RANGES[key];
      if (!spec) {
        throw commandError("UNSUPPORTED_BASIC_PARAMETER", "The BASIC panel has no supported control named: " + key);
      }
      const requested = adjustments[key];
      if (typeof requested !== "number" || !Number.isFinite(requested)) {
        throw commandError("INVALID_VALUE", spec.label + " must be a finite number.");
      }
      const current = state.params[key];
      if (typeof current !== "number" || !Number.isFinite(current)) {
        throw commandError("CURRENT_VALUE_UNAVAILABLE", "SafeLight current " + spec.label + " value is unavailable.");
      }
      // set = target value; adjust = relative delta. Preserve decimal values.
      const value = operation === "adjust" ? current + requested : requested;
      if (!Number.isFinite(value) || value < spec.min || value > spec.max) {
        throw commandError("VALUE_OUT_OF_RANGE", spec.label + " must remain between " + spec.min + " and " + spec.max + spec.unit + ".");
      }
      updates[key] = value;
      if (value !== current) changedKeys.push(key);
    }

    if (changedKeys.length === 0) {
      return {
        status: "unchanged",
        panel: "BASIC",
        operation,
        photo_id: state.photoId,
        adjustments: updates,
        message: "The active photograph already has all requested BASIC values. No edit was created."
      };
    }

    // Validate every value before writing any value; commit them together.
    for (const key of changedKeys) state.setParam(key, updates[key]);

    const detail = changedKeys.map(key => {
      const spec = BASIC_ADJUSTMENT_RANGES[key];
      const value = updates[key];
      return spec.label + " " + (value > 0 ? "+" : "") + value + spec.unit;
    }).join(" · ");
    await state.commitEdit("Bionic — BASIC", { detail });

    return {
      status: "applied",
      panel: "BASIC",
      operation,
      photo_id: state.photoId,
      adjustments: Object.fromEntries(changedKeys.map(key => [key, updates[key]])),
      changed_parameter_count: changedKeys.length,
      undo: "All requested BASIC changes are saved as one SafeLight history step.",
      message: "BASIC adjustments applied to the active Develop photo."
    };
  }

  function BionicPanel() {
    const [status, setStatus] = useState("Not checked");
    const [busy, setBusy] = useState(false);
    const [listening, setListening] = useState(false);
    const [listenerBusy, setListenerBusy] = useState(false);
    const [listenerStatus, setListenerStatus] = useState("Stopped");

    async function checkBridge() {
      setBusy(true);
      setStatus("Checking local Bridge...");

      try {
        const allowed = await api.network.requestAccess(bridgeOrigin);

        if (!allowed) {
          setStatus("Permission not granted");
          return;
        }

        if (!(await api.network.hasAccess(bridgeOrigin))) {
          setStatus("Permission not available");
          return;
        }

        const response = await api.network.fetch(
          bridgeOrigin + "/status"
        );

        if (!response.ok) {
          throw new Error("HTTP " + response.status);
        }

        const data = await response.json();

        if (data.status !== "online") {
          throw new Error("Bridge is not online");
        }

        const queue = Number.isInteger(data.queue_size)
          ? data.queue_size
          : "?";

        setStatus(
          "Online (v" + data.version + ", queue " + queue + ")"
        );
      } catch (error) {
        setStatus("Connection failed: " + error.message);
      } finally {
        setBusy(false);
      }
    }

    async function toggleListener() {
      if (listening) {
        setListening(false);
        setListenerStatus("Stopped");
        return;
      }

      setListenerBusy(true);
      setListenerStatus("Requesting permission...");

      try {
        const allowed = await api.network.requestAccess(bridgeOrigin);

        if (!allowed) {
          setListenerStatus("Permission not granted");
          return;
        }

        if (!(await api.network.hasAccess(bridgeOrigin))) {
          setListenerStatus("Permission not available");
          return;
        }

        setListening(true);
        setListenerStatus("Listener active");
      } catch (error) {
        setListenerStatus("Start failed: " + error.message);
      } finally {
        setListenerBusy(false);
      }
    }

    useEffect(() => {
      if (!listening) return;

      let cancelled = false;
      let timer;

      async function submitResult(requestId, result) {
        const response = await api.network.fetch(
          bridgeOrigin + "/v1/commands/" +
          encodeURIComponent(requestId) + "/result",
          {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify(result),
            timeoutMs: 5000
          }
        );

        if (!response.ok) {
          throw new Error(
            "Result submission failed: HTTP " + response.status
          );
        }
      }

      async function executeCommand(command) {
        const envelope = {
          protocol_version: "0.1",
          request_id: command.request_id,
          ok: false,
          result: null,
          error: null
        };

        try {
          if (
            command.protocol_version !== "0.1" ||
            !command.payload ||
            typeof command.payload !== "object" ||
            Array.isArray(command.payload)
          ) {
            throw commandError(
              "INVALID_COMMAND",
              "Invalid command envelope."
            );
          }

          if (
            command.command === "safelight.ping" &&
            Object.keys(command.payload).length === 0
          ) {
            envelope.result = {
              component: "safelight-extension",
              status: "online"
            };

          } else if (
            command.command === "safelight.preview_auto_tone" &&
            Object.keys(command.payload).length === 0
          ) {
            setListenerStatus("Calculating Auto Tone preview...");
            envelope.result = await previewAutoTone();

          } else if (
            command.command === "safelight.apply_auto_tone" &&
            Object.keys(command.payload).length === 1 &&
            typeof command.payload.plan_id === "string"
          ) {
            setListenerStatus("Applying Auto Tone...");
            envelope.result = await applyAutoTone(command.payload);

          } else if (command.command === "safelight.basic.set_adjustments") {
            setListenerStatus("Applying BASIC adjustments...");
            envelope.result = await applyBasicAdjustments(command.payload);

          } else {
            throw commandError(
              "UNSUPPORTED_COMMAND",
              "Unsupported command or invalid payload."
            );
          }

          envelope.ok = true;

        } catch (error) {
          envelope.ok = false;
          envelope.result = null;
          envelope.error = {
            code: error.code || "COMMAND_FAILED",
            message: error.message || "SafeLight command failed.",
            retryable: false
          };
        }

        await submitResult(command.request_id, envelope);

        if (envelope.ok) {
          const messages = {
            "safelight.ping": "Bridge ping successful",
            "safelight.preview_auto_tone": "Auto Tone preview ready",
            "safelight.apply_auto_tone": "Auto Tone applied",
            "safelight.basic.set_adjustments": "BASIC adjustments applied"
          };

          setListenerStatus(
            messages[command.command] || "Command completed"
          );
        } else {
          setListenerStatus(
            "Command rejected: " + envelope.error.message
          );
        }
      }

      async function poll() {
        let delay = 1000;

        try {
          const response = await api.network.fetch(
            bridgeOrigin + "/v1/commands/next",
            { timeoutMs: 5000 }
          );

          if (response.status === 200) {
            const command = await response.json();

            if (
              !command ||
              typeof command.request_id !== "string"
            ) {
              throw new Error("Invalid command received");
            }

            await executeCommand(command);

          } else if (response.status === 204) {
            setListenerStatus("Listening — no pending commands");
          } else {
            throw new Error("HTTP " + response.status);
          }

        } catch (error) {
          delay = 3000;
          setListenerStatus("Listener error: " + error.message);
        }

        if (!cancelled) {
          timer = setTimeout(poll, delay);
        }
      }

      poll();

      return () => {
        cancelled = true;
        if (timer !== undefined) clearTimeout(timer);
      };
    }, [listening]);

    return h("div", {
      style: {
        display: "flex",
        flexDirection: "column",
        gap: "12px",
        padding: "12px"
      }
    },
      h("div", {
        style: {
          fontSize: "16px",
          fontWeight: "600"
        }
      }, "SafeLight goes Bionic"),

      h("div", null, "Extension loaded"),

      h("button", {
        onClick: checkBridge,
        disabled: busy,
        style: { padding: "8px", cursor: "pointer" }
      }, busy ? "Checking..." : "Check Bridge"),

      h("div", {
        style: {
          padding: "10px",
          borderRadius: "6px",
          background: "var(--color-surface-2)"
        }
      }, "Bridge status: " + status),

      h("button", {
        onClick: toggleListener,
        disabled: listenerBusy,
        style: { padding: "8px", cursor: "pointer" }
      },
        listenerBusy
          ? "Starting..."
          : listening
            ? "Stop Bridge Listener"
            : "Start Bridge Listener"
      ),

      h("div", {
        style: {
          padding: "10px",
          borderRadius: "6px",
          background: "var(--color-surface-2)"
        }
      }, "Command listener: " + listenerStatus),

      h("div", {
        style: {
          fontSize: "12px",
          opacity: "0.7"
        }
      }, "Auto Tone preview and apply — maximum 10 photos per batch.")
    );
  }

  api.registerPanel({
    id: "com.marcrphoto.safelight-bionic.panel",
    title: "Bionic",
    component: BionicPanel,
    defaultDock: {
      module: "develop",
      direction: "right",
      width: 280
    },
    modules: ["develop"]
  });
}
