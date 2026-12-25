# The assembled copy exists only in the Docker build.
FROM node:24-alpine AS prepared
WORKDIR /work
COPY backend/src/ backend/src/
COPY frontend/ frontend/
COPY extensions/cinebot/ extensions/cinebot/
RUN node extensions/cinebot/prepare.mjs /merged

FROM maven:3.9-eclipse-temurin-25 AS java-build
WORKDIR /app
COPY backend/pom.xml .
RUN mvn -q -DskipTests dependency:go-offline
COPY --from=prepared /merged/backend/src ./src
RUN mvn -q -DskipTests package

FROM eclipse-temurin:25-jre AS api
WORKDIR /app
COPY --from=java-build /app/target/*.jar ./app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-XX:+UseContainerSupport", "-jar", "/app/app.jar"]

FROM node:24-alpine AS dependencies
WORKDIR /app
COPY frontend/package*.json ./
RUN npm install

FROM node:24-alpine AS web-build
WORKDIR /app
ARG NEXT_PUBLIC_API_URL=/api
ENV NEXT_PUBLIC_API_URL=$NEXT_PUBLIC_API_URL
COPY --from=dependencies /app/node_modules ./node_modules
COPY --from=prepared /merged/frontend/ ./
RUN npm run build

FROM node:24-alpine AS web
WORKDIR /app
ENV NODE_ENV=production HOSTNAME=0.0.0.0 PORT=3000
COPY --from=web-build /app/.next/standalone ./
COPY --from=web-build /app/.next/static ./.next/static
COPY --from=web-build /app/public ./public
EXPOSE 3000
CMD ["node", "server.js"]
