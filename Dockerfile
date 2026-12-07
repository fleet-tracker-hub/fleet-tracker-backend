# syntax=docker/dockerfile:1
#
# fleet-tracker-backend (Java 25, Spring Boot, Maven) -> be-api on :18080.
#
# Built by fleet-tracker-platform's docker-compose.yml:
#   build.context = source/backend
#   build.additional_contexts.apispec = source/api-spec   (the OpenAPI spec repo)
#
# The pom generates Spring interfaces from ../api-spec/openapi.yaml, so the spec
# is copied to /build/api-spec next to /build/backend. If the apispec context is
# not supplied (plain `docker build .`), the pom's vendored-openapi profile falls
# back to src/main/openapi/openapi.yaml.
# Empty by default; compose's additional_contexts.apispec replaces this stage.
FROM scratch AS apispec

FROM maven:3.9-eclipse-temurin-25 AS build
WORKDIR /build/backend

# Resolve dependencies first so they are cached until the pom changes.
COPY pom.xml .
RUN --mount=type=cache,target=/root/.m2 mvn -B -q dependency:go-offline -DskipTests || true

COPY src ./src
COPY --from=apispec / /build/api-spec/
RUN --mount=type=cache,target=/root/.m2 mvn -B -q package -DskipTests \
 && cp target/fleet-tracker-backend-*.jar /build/app.jar

FROM eclipse-temurin:25-jre
WORKDIR /app
COPY --from=build /build/app.jar app.jar
EXPOSE 18080
# Compose's healthcheck uses bash (/dev/tcp), which this Ubuntu-based image has.
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
