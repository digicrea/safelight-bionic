from mcp.server import MCPServer

mcp = MCPServer(
    "SafeLight Bionic MCP Test",
    version="0.1.0",
    instructions="Isolated MCP connectivity test for SafeLight Bionic."
)


@mcp.tool()
def bridge_ping() -> str:
    """Check whether the Bionic MCP Bridge is responding."""
    return "Bionic MCP Bridge: online (v0.1.0). Test successful."


if __name__ == "__main__":
    mcp.run()
