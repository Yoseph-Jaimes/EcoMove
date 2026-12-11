
# Etapa 1: Construcción del proyecto
FROM maven:3.9.9-eclipse-temurin-17 AS build

WORKDIR /app

COPY pom.xml .

COPY src ./src

RUN mvn clean package -DskipTests

# Etapa 2: Ejecución de Spring Boot
FROM eclipse-temurin:17-jre

WORKDIR /app

COPY --from=build /app/target/backend-cliente-0.0.1-SNAPSHOT.jar app.jar

EXPOSE 8081

ENV PORT=8081

ENTRYPOINT ["java", "-Dserver.port=${PORT:8081}", "-jar", "app.jar"]
