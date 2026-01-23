# Stage 1: Build the application
FROM maven:3.9-eclipse-temurin-21 AS build

WORKDIR /app

# Copy the pom.xml and download dependencies
COPY pom.xml .
# Download dependencies first to cache this layer
RUN mvn dependency:go-offline -B

# Copy the source code
COPY src ./src

# Build the application
# -DskipTests skips running tests during the build to speed it up (tests should be run in CI/CD pipeline)
RUN mvn clean package -DskipTests

# Stage 2: Create the runtime image
FROM eclipse-temurin:21-jre-alpine AS runtime

# Set working directory
WORKDIR /app

# Create a non-root user for security
RUN addgroup -S spring && adduser -S spring -G spring
USER spring:spring

# Copy the jar file from the build stage
# The wildcard *.jar ensures we copy the jar regardless of the specific version name, 
# but we should be careful if multiple jars exist. Usually target/ has one runnable jar.
COPY --from=build /app/target/*.jar app.jar

# Expose the port the app runs on
EXPOSE 8080

# Environment variable for JVM options (optional, can be overridden)
ENV JAVA_OPTS=""

# Set active profile to 'aws'
ENV SPRING_PROFILES_ACTIVE=aws

# Run the application
ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar"]
