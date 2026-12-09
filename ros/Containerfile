FROM docker.io/dlanguage/dmd:2.111.0

WORKDIR /app
COPY . .

RUN dub build --build=release

ENV PORT=8080
ENV BIND_ADDRESS=0.0.0.0
ENV ROS_MIDDLEWARE=simulated-dds
ENV ROS_DOMAIN_ID=0
ENV AUTH_MODE=none
ENV AUTH_BEARER_TOKEN=
ENV TENANT_MODE=optional
ENV ALLOWED_TENANTS=

EXPOSE 8080

CMD ["./uim-ros-service"]
