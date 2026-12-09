# NAF v4 - uim-ros-service

## A.1 Capability View

Capability delivered:

- ROS / ROS2 DDS-style topic publish and inspection service.
- API-first integration and browser-friendly MVC workflows.

## A.2 Logical View

Primary logical components:

- ROS API Controller
- ROS Web Controller
- Publish Message Use Case
- List Topics Use Case
- List QoS Profiles Use Case
- Peek Topic Messages Use Case
- DDS Gateway Port
- In-memory DDS Adapter

## A.3 Service View

Exposed services:

- JSON endpoints under /v1/ros/*.
- HTML endpoints under /, /publish, and /topics/*.

## A.4 Deployment View

Deployment targets:

- Native binary process
- Docker/Podman OCI container
- Cloud Foundry binary app
- Kubernetes deployment and service manifests

## A.5 Security View

Current baseline:

- Input validation for topic and payload.
- Optional bearer auth and tenant controls for protected routes.

Recommended next steps:

- Integrate OAuth2/JWT introspection.
- Integrate real DDS transport adapter for CycloneDDS/FastDDS.
- Add rate limiting for publish endpoints.

## A.6 Information View

Core information objects:

- PublishRequest
- PublishResult
- RosMessage
- RosQosProfile

## A.7 Standards View

Implementation standards:

- Language: D
- HTTP framework: vibe.d
- Architecture: Clean + Hexagonal
- Messaging concept: ROS / ROS2 DDS topic model
- Container format: OCI
- Orchestration: Kubernetes manifests
