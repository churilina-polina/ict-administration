FROM node:22-alpine
RUN npm install -g supergateway@3 @modelcontextprotocol/server-filesystem
WORKDIR /workspace
EXPOSE 8001
# Готовый filesystem MCP-сервер работает через stdio; supergateway выставляет его по HTTP
CMD ["supergateway", "--stdio", "mcp-server-filesystem /workspace", "--outputTransport", "streamableHttp", "--stateful", "--sessionTimeout", "600000", "--port", "8001", "--healthEndpoint", "/health"]
