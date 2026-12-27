---
type: domain
title: AWS Bedrock AI Modules (Budget, Landscape, SkateTricks, Trivia)
description: Spring AI Bedrock Claude Haiku 5.5 rules, Nova 2 Omni image generation, S3 Vectors RAG, MediaConvert transcoding, and Budget privacy invariants.
tags: [ai, bedrock, spring-ai, budget, landscape, skatetricks, trivia, vectors, mediaconvert]
---

# AWS Bedrock AI Modules

## Shared Spring AI / Bedrock Rules

- Default chat/vision model: `us.anthropic.claude-haiku-5-5` (`PERSONAL_BEDROCK_CHAT_MODEL`).
- **Never set `temperature`** in Spring AI config or per-request `BedrockChatOptions`—Claude Haiku 5.5 rejects it.
- **Multimodal messages:** Build `UserMessage` with `org.springframework.ai.content.Media` (not `.chat.messages.Media`) and use `String.format()`—never `PromptTemplate` with multimodal inputs.
- **`PromptTemplate` JSON examples:** Escape curly braces as `{{` / `}}` (applies to `FinancialPeaceQuestionGenerator` in `trivia`).
- **Structured output:** Annotate response schema records with `@JsonIgnoreProperties(ignoreUnknown = true)` and lead prompts with strict JSON-only instructions.

## Module-Specific Invariants

- **`budget`:** Private zero-based budgeting chat using Spring AI session memory scoped by `user:{authenticatedUserId}:budget:{conversationUuid}` (derived from Spring Security). Accepts up to 3 attachments (PDF/CSV/UTF-8 TXT, 5 MB each); extracted text is sent only in a per-request system prompt as untrusted data and is **never persisted** to DB or session memory.
- **`landscape`:** Uses Bedrock Claude for yard analysis/seasonal text, **Amazon Nova 2 Omni** (`us.amazon.nova-2-omni-v1:0`) via Converse API (`LandscapeImageGenerationService`) for base64 PNG seasonal previews, USDA Plants API/Gallery (24h Caffeine cache), S3 + CloudFront storage, and Fabric.js placement canvas.
- **`skatetricks`:** Local DJL/PyTorch YOLO pose estimation (pre-loaded at `@PostConstruct`) + Bedrock Claude vision + **S3 Vectors** RAG (`amazon.titan-embed-text-v2:0`, 1024d, `skatetricks.vectorstore.enabled=false` in dev). Both stored and queried vectors MUST embed `PoseData.toEmbeddingText()` (not `toPromptText()`). Long-running video conversion/analysis runs async via `ExecutorService` with 2s HTTP status polling. `AwsMediaConvertVideoTranscoder` resolves the MediaConvert endpoint at runtime via `DescribeEndpoints`—do not set `SKATETRICKS_MEDIACONVERT_ENDPOINT`.
- **`trivia`:** AI-generated FPU trivia with STOMP/SockJS multiplayer; requires shared magic-link auth.

## Source Files

- `src/main/java/biz/thonbecker/personal/budget/`
- `src/main/java/biz/thonbecker/personal/landscape/`
- `src/main/java/biz/thonbecker/personal/skatetricks/`
- `src/main/java/biz/thonbecker/personal/trivia/`

