# UML - uim-ros-service

## Class diagram

```mermaid
classDiagram
    class PublishRequest {
      +string topic
      +string payload
      +string encoding
      +string qosProfile
    }

    class PublishResult {
      +bool success
      +int statusCode
      +string messageId
      +string transport
      +string error
    }

    class RosMessage {
      +string id
      +string topic
      +string payload
      +string encoding
      +string timestamp
      +string qosProfile
    }

    class RosQosProfile {
      +string name
      +string reliability
      +string durability
      +uint historyDepth
    }

    class IDdsGateway {
      <<interface>>
      +publish(PublishRequest) PublishResult
      +listTopics() string[]
      +listQosProfiles() RosQosProfile[]
      +pullRecent(topic, limit) RosMessage[]
    }

    class InMemoryDdsGateway
    class PublishMessageUseCase
    class ListTopicsUseCase
    class ListQosProfilesUseCase
    class PeekTopicMessagesUseCase
    class ApiController
    class WebController

    InMemoryDdsGateway ..|> IDdsGateway
    PublishMessageUseCase --> IDdsGateway
    ListTopicsUseCase --> IDdsGateway
    ListQosProfilesUseCase --> IDdsGateway
    PeekTopicMessagesUseCase --> IDdsGateway
    ApiController --> PublishMessageUseCase
    ApiController --> ListTopicsUseCase
    ApiController --> ListQosProfilesUseCase
    ApiController --> PeekTopicMessagesUseCase
    WebController --> PublishMessageUseCase
    WebController --> ListTopicsUseCase
    WebController --> ListQosProfilesUseCase
    WebController --> PeekTopicMessagesUseCase
```

## Sequence diagram - JSON publish

```mermaid
sequenceDiagram
    autonumber
    participant Client
    participant API as ApiController
    participant UC as PublishMessageUseCase
    participant GW as IDdsGateway

    Client->>API: POST /v1/ros/publish
    API->>UC: execute(PublishCommand)
    UC->>GW: publish(request)
    GW-->>UC: PublishResult
    UC-->>API: PublishResult
    API-->>Client: 200/400 + JSON
```

## Sequence diagram - MVC publish

```mermaid
sequenceDiagram
    autonumber
    participant Browser
    participant WEB as WebController
    participant UC as PublishMessageUseCase
    participant GW as IDdsGateway

    Browser->>WEB: POST /publish
    WEB->>UC: execute(PublishCommand)
    UC->>GW: publish(request)
    GW-->>UC: PublishResult
    UC-->>WEB: PublishResult
    WEB-->>Browser: HTML result page
```
