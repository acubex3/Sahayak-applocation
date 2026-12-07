FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /src
COPY . .
RUN mvn -B -q -pl notifications-service -am package -DskipTests \
    && cp "$(ls notifications-service/target/*.jar | grep -v '/original-' | head -n1)" /src/app.jar

FROM eclipse-temurin:17-jre
RUN useradd --system --no-create-home sahayak
WORKDIR /app
COPY --from=build /src/app.jar app.jar
USER sahayak
ENV SERVER_PORT=8080
EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "/app/app.jar"]
