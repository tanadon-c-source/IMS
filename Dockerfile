# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# IMS — Industrial NOC Monitoring System
# Multi-stage Dockerfile for optimized production images
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

# Build stage: compile and prepare Node-RED environment
FROM nodered/node-red:4.0.5-22-minimal AS builder

WORKDIR /tmp

# Copy package manifest
COPY nodered_data/package.json ./

# Install dependencies with production flag
RUN npm install --production --no-audit --no-fund && \
    npm cache clean --force

# Runtime stage: minimal production image
FROM nodered/node-red:4.0.5-22-minimal

# Set security labels
LABEL maintainer="IMS Team" \
      description="Industrial NOC Monitoring System — Node-RED orchestration layer" \
      version="1.0"

# Configure Node-RED environment for production
ENV NODE_RED_ENABLE_PROJECTS=false \
    NODE_OPTIONS="--max-old-space-size=2048" \
    NODE_RED_EXTRA_NODE_PATH=/usr/src/node_modules \
    NODE_ENV=production

# Copy precompiled node_modules from builder
COPY --from=builder /tmp/node_modules /usr/src/node_modules

# Verify environment is set up
RUN node --version && npm --version && \
    ls -la /usr/src/node_modules | head -5

# Use non-root user (inherited from nodered/node-red base image)
USER node

# Expose Node-RED port
EXPOSE 1880

# Health check for production readiness
HEALTHCHECK --interval=30s --timeout=5s --start-period=45s --retries=5 \
    CMD node -e "const http=require('http');const req=http.get('http://127.0.0.1:1880/',res=>process.exit(res.statusCode&&res.statusCode<500?0:1));req.on('error',()=>process.exit(1));req.setTimeout(3000,()=>{req.destroy();process.exit(1);})"

# Node-RED will handle startup
CMD ["node", "-u", "/usr/src/node_modules", "/data/node_modules/node-red/red.js", "--userDir", "/data"]
