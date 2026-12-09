# uim-ros-service

A ROS / ROS2 DDS-oriented service implemented with D and vibe.d using Clean and Hexagonal architecture.

Features:

- Publish ROS-style topic payloads through HTTP JSON endpoints.
- Inspect topics, QoS profiles, and recent messages.
- Render MVC HTML pages for interactive publish/inspect workflows.
- Deployable to Docker, Podman, Cloud Foundry, and Kubernetes.

## Architecture layout

```text
ros/
├── dub.sdl
├── Dockerfile
├── Containerfile
├── manifest.yml
├── k8s/
│   ├── namespace.yaml
│   ├── configmap.yaml
│   ├── deployment.yaml
│   └── service.yaml
├── README.md
├── Readme.md
├── Nafv4.md
├── UML.md
└── source/
    ├── app.d
    └── uim/infrastructure/ros_service/
        ├── domain/
        │   ├── entities/ros_message.d
        │   └── ports/dds/dds_gateway.d
        ├── application/
        │   ├── dto/publish_command.d
        │   └── usecases/
        │       ├── publish_message.d
        │       ├── list_topics.d
        │       ├── list_qos_profiles.d
        │       └── peek_topic_messages.d
        └── infrastructure/
            ├── dds/inmemory_dds_gateway.d
            └── http/
                ├── security/auth_guard.d
                ├── controllers/api_controller.d
                ├── controllers/web_controller.d
                └── views/html_renderer.d
```

## JSON API

| Method | Path | Description |
| --- | --- | --- |
| GET | /health | Health check |
| GET | /v1/ros/topics | List discovered topics |
| GET | /v1/ros/qos | List ROS/ROS2 DDS QoS profiles |
| GET | /v1/ros/topics/{topicPath} | Inspect recent messages of a topic |
| POST | /v1/ros/publish | Publish payload to a topic |

Publish request example:

```json
{
  "topic": "/robot/cmd_vel",
  "payload": "{\"linear\":0.2,\"angular\":0.0}",
  "encoding": "json",
  "qosProfile": "default"
}
```

## MVC HTML routes

| Method | Path | Description |
| --- | --- | --- |
| GET | / | Dashboard topics and QoS |
| GET | /publish | Publish form page |
| POST | /publish | Submit message publish |
| GET | /topics/{topicPath} | Topic recent messages |

## Environment variables

| Variable | Default | Description |
| --- | --- | --- |
| PORT | 8080 | HTTP listen port |
| BIND_ADDRESS | 0.0.0.0 | Bind address |
| ROS_MIDDLEWARE | simulated-dds | Transport tag (for adapter metadata) |
| ROS_DOMAIN_ID | 0 | DDS domain identifier string |
| MAX_PAYLOAD_BYTES | 1048576 | Max accepted publish payload size |
| AUTH_MODE | none | `none` or `bearer` API/web protection mode |
| AUTH_BEARER_TOKEN | (empty) | Expected Bearer token when `AUTH_MODE=bearer` |
| TENANT_MODE | optional | `optional` or `required` tenant header enforcement mode |
| ALLOWED_TENANTS | (empty) | Comma-separated allow-list for `X-Tenant-Id` |

## Security and tenancy

- Protected API operations (when auth is enabled): `/v1/ros/*` except `/health`.
- Protected HTML operations (when auth is enabled): `/`, `/publish`, `/topics/*`.
- Use `AUTH_MODE=bearer` and `AUTH_BEARER_TOKEN=<token>` to enforce token auth.
- Set `TENANT_MODE=required` to require `X-Tenant-Id` for protected operations.
- Use `ALLOWED_TENANTS` to restrict accepted tenant IDs.

## Local run

```bash
cd ros
dub run
```

## Docker

```bash
docker build -t uim-ros-service .
docker run --rm -p 8080:8080 uim-ros-service
```

## Podman

```bash
podman build -t uim-ros-service .
podman run --rm -p 8080:8080 uim-ros-service
```

## Cloud Foundry

```bash
cf push -f manifest.yml
```

## Kubernetes

```bash
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
```
