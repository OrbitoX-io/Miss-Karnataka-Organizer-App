FROM node:22-bookworm-slim AS base
WORKDIR /app
RUN corepack enable

FROM base AS deps
COPY package.json pnpm-workspace.yaml pnpm-lock.yaml ./
COPY packages/api-contracts/package.json ./packages/api-contracts/
COPY packages/design-tokens/package.json ./packages/design-tokens/
COPY packages/shared-types/package.json ./packages/shared-types/
COPY packages/validation/package.json ./packages/validation/
COPY apps/admin/organizer-portal/package.json ./apps/admin/organizer-portal/
RUN pnpm install --frozen-lockfile --filter @mk/organizer-portal...

FROM deps AS build
COPY tsconfig.base.json ./
COPY packages/api-contracts ./packages/api-contracts
COPY packages/design-tokens ./packages/design-tokens
COPY packages/shared-types ./packages/shared-types
COPY packages/validation ./packages/validation
COPY apps/admin/organizer-portal ./apps/admin/organizer-portal
RUN pnpm --filter @mk/api-contracts build \
  && pnpm --filter @mk/organizer-portal build

FROM node:22-bookworm-slim AS runner
WORKDIR /app
ENV NODE_ENV=production
RUN groupadd -g 10001 mkweb && useradd -u 10001 -g 10001 -m -s /usr/sbin/nologin mkweb
COPY --from=build --chown=10001:10001 /app/apps/admin/organizer-portal/.next/standalone ./
COPY --from=build --chown=10001:10001 /app/apps/admin/organizer-portal/.next/static ./apps/admin/organizer-portal/.next/static
COPY --from=build --chown=10001:10001 /app/apps/admin/organizer-portal/public ./apps/admin/organizer-portal/public
USER 10001:10001
EXPOSE 3001
CMD ["node", "apps/admin/organizer-portal/server.js"]
