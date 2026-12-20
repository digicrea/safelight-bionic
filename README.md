# SafeLight Bionic

**An experimental local AI integration for SafeLight.**

> **Early development — version 0.1.0**
>
> SafeLight Bionic is at the very beginning of its development.
> This first release is a basic proof of concept, intended to establish
> communication between an AI assistant and the SafeLight photo editor.
> It is not a finished product or a production-ready release.
>
> More features, improved workflows, better usability and a proper
> installation and update system are planned for future releases.

## What is SafeLight Bionic?

The goal is to let photographers control selected editing operations
in SafeLight through natural-language instructions to a local AI
assistant running in LM Studio Bionic.

Instead of manually adjusting every parameter, the photographer
can ask the assistant to analyse or modify a photograph. SafeLight
performs the actual image-processing operations through its own API.

The project is designed around three components:

- **Bionic:** the AI assistant and decision-making interface.
- **Python Bridge:** communication between Bionic and SafeLight.
- **SafeLight Extension:** the interface and execution layer inside
  the photo editor.

## What works in version 0.1.0?

The first end-to-end integration has been successfully tested.

- Communication between LM Studio Bionic and SafeLight.
- Local MCP connection through a Python bridge.
- Connection and status checks.
- Native SafeLight Auto Tone analysis of selected photographs.
- A separate preview and apply operation.
- Application of Auto Tone settings to the SafeLight RAW development.

The current Auto Tone implementation supports up to ten selected
photographs per batch. A preview expires after five minutes and
must be explicitly applied.

The original RAW files are never modified. Adjustments are stored
as non-destructive development settings in SafeLight and can be
undone through its editing history.

## What comes next?

This is only the starting point. Planned development includes:

- Manual exposure and brightness adjustments.
- Contrast, highlights, shadows, whites and blacks control.
- Natural-language editing instructions.
- More advanced photographic operations.
- Improved preview and feedback in the extension.
- Easier installation and configuration.
- Automatic update mechanisms for the extension and Python Bridge.
- Documentation, testing and regular releases.

Features will be introduced gradually and tested before being
included in a release.

## Current development environment

The first working integration has been tested with:

- SafeLight 3.2.12
- LM Studio Bionic 1.2.6+2
- Python 3.14.4
- MCP Python SDK 2.4.0
- Kubuntu 26.04 / KDE Plasma

These are the versions used for the initial development and do not
yet represent a guarantee of compatibility with other systems.

## Development status

**Experimental / proof of concept.**

The current setup is developer-oriented and still requires manual
configuration. Installation and updates have not yet been packaged
for ordinary users.

Interfaces, commands and internal protocols may change as the
project develops. Use it for testing and experimentation.

## Project direction

SafeLight Bionic aims to become a practical AI companion for
photographers: an assistant that understands photographic
instructions and uses SafeLight's own editing capabilities to
carry them out.

The ambition is simple: talk about the photograph, decide what
needs improving, and let SafeLight do the work.
