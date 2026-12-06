FROM node:24-slim

WORKDIR /app

RUN mkdir -p /app/node_modules /app/.next && chown -R node:node /app

USER node

COPY --chown=node:node package*.json ./

RUN npm ci

COPY --chown=node:node . .

EXPOSE 3000

CMD ["npm", "run", "dev", "--", "--hostname", "0.0.0.0"]