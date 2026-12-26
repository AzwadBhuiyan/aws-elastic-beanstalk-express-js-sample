# Step 1: install the production packages only
FROM node:24-alpine AS packages
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

# Step 2: the image that runs. Tests, pipeline and build tools stay out of it.
FROM node:24-alpine
ENV NODE_ENV=production
WORKDIR /app
COPY --from=packages /app/node_modules ./node_modules
COPY package.json app.js ./

# The files belong to root and the app runs as "node", so it cannot change its own code
USER node
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=3s CMD ["wget", "-q", "-O", "/dev/null", "http://127.0.0.1:3000/"]
CMD ["node", "app.js"]
