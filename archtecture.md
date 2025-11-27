# System Architecture Overview

This document provides a clean, production-grade system architecture for a Pinterest‑style platform with:

* A custom Python API (no Flask, FastAPI, Django, or frameworks)
* MCP-based integration (Model Context Protocol)
* Modular service layer
* Self-managed storage and infrastructure
* Secure image processing pipeline
* Search, recommendations, and user management

---

## 1. High-Level System Diagram

```
LLM Client (ChatGPT / Claude)
        │
        │  MCP (JSON-RPC over stdio / sockets)
        ▼
┌────────────────────────────────────────┐
│          MCP Server (Python)          │
│  - Tool registration                   │
│  - JSON schema                         │
│  - Authentication wrappers             │
│  - Dispatcher & routing                │
└───────────────────┬────────────────────┘
                    │ calls service layer
                    ▼
┌────────────────────────────────────────┐
│       Custom API Service Layer         │
│  - boards.py                           │
│  - pins.py                             │
│  - images.py (processing)              │
│  - search.py                           │
│  - auth.py                             │
│  - recommender.py                      │
│  - security.py                         │
└───────────────────┬────────────────────┘
                    │ storage adapters
                    ▼
┌────────────────────────────────────────┐
│        Storage & Infrastructure        │
│  - PostgreSQL (metadata)               │
│  - MinIO (image storage)               │
│  - Redis (cache / sessions)            │
│  - Optional: Milvus / Weaviate         │
└────────────────────────────────────────┘
```

---

## 2. Component Summary

### **2.1 MCP Server**

The MCP server acts as the interface layer between an LLM client and your custom API modules.

Responsibilities:

* Registering tools
* Providing JSON schema definitions
* Authenticating requests
* Dispatching calls to services
* Returning structured JSON responses

Directory example:

```
mcp_server/
    main.py
    schemas/
    tools/
    router.py
    dispatcher.py
```

---

## 3. Custom API Service Layer

This is the core of the system. All functionality is delivered through simple, pure Python classes.

Modules include:

```
services/
    boards.py       # create/list boards
    pins.py         # pin logic
    images.py       # image processing pipeline
    search.py       # text & vector search
    auth.py         # JWT/session logic
    recommender.py  # similarity + feed ranking
    security.py     # rate limits, ACLs
```

Each service is:

* Stateless
* Testable
* Pure Python
* Called only by the MCP layer

Example service method signature:

```
def list_boards(self, user_id: str) -> list: ...
```

---

## 4. Image Pipeline Architecture

A secure and production-quality image pipeline consists of:

1. **Validation Module**

   * File type detection
   * Size, dimensions, metadata checks

2. **Malware Scanning**

   * ClamAV integration

3. **Re-Encoding / Normalization**

   * Strip EXIF
   * Re-encode to safe formats

4. **Metadata Extraction**

   * Colors
   * Text via OCR (optional)
   * Style/aesthetic classifier

5. **Storage**

   * Upload to MinIO
   * Create pin metadata entry

Pipeline directory:

```
pipeline/
    validate.py
    scan.py
    reencode.py
    classify.py
    palette.py
```

---

## 5. Storage Layer

This layer provides thin, explicit wrappers around core infrastructure.

### **5.1 PostgreSQL (database)**

Used for:

* Users
* Boards
* Pins
* Permissions
* Activity logs

### **5.2 MinIO (object storage)**

Stores:

* Uploaded original images
* Processed/normalized images

### **5.3 Redis (cache)**

Used for:

* Rate limiting
* Sessions/JWT invalidation
* Temporary processing state

### **5.4 Vector Storage (optional)**

* Milvus / Weaviate / PGVector
* Stores embeddings for aesthetic search

Directory:

```
storage/
    db.py
    cache.py
    bucket.py
    vectors.py
```

---

## 6. MCP Tool Design

Each capability is exposed as a tool.

Example tool list:

```
- add_pin
- delete_pin
- list_pins
- list_boards
- create_board
- search_text
- search_color_palette
- recommend_related_pins
```

Each MCP tool:

* Has input schema
* Has output schema
* Calls one service method

---

## 7. Security Architecture

Security is built into:

### **7.1 Authentication**

* JWT or signed session tokens
* MCP tokens passed in tool metadata

### **7.2 Authorization**

* Board access control lists
* Pin visibility rules

### **7.3 Input Sanitization**

* Even for images
* JSON schema validation

### **7.4 Rate Limiting**

* Redis-based token buckets per user

---

## 8. Optional Modules

These are extensions that impress recruiters while being practical.

### **8.1 Trend Analyzer**

* Color/fashion clustering
* Time-series tracking
* Seasonality predictions

### **8.2 Fashion/Aesthetic Classifier**

* "Clean girl" aesthetic
* "Cottagecore"
* "Streetwear"
* "Y2K"

### **8.3 Moodboard Generator**

* Auto-build boards from prompts

---

## 9. Deployment Overview

Typical deployment setup:

```
Docker Compose:
    - mcp_server
    - postgres
    - redis
    - minio
    - clamav

CI/CD:
    - Lint → Type-check → Tests → Build → Deploy
```

---

## 10. Why This Architecture Is Recruiter-Friendly

* Clean separation of concerns
* Pure Python engineering (no trendy frameworks)
* Clear service layer
* Structured, future-proof storage
* MCP interface demonstrates LLM-integrated engineering
* Shows originality *without* overengineering

---

## 11. Future Expansion

* User analytics & behavioral clustering
* Social graph / follow model
* Real-time activity streams
* Progressive Web App frontend

