# CLI 输出规范

本文档描述 `openapi-to-mcp` 工具在不同参数组合下的 stdout 输出格式和 exit code，供调用方解析并组织前端提示信息。

## 参数说明

| 参数 | 类型 | 说明 |
|---|---|---|
| `--validate` | bool | 校验 OAS 文档是否符合 OpenAPI 规范 |
| `--mcp-compat` | string | MCP 兼容性校验模式：`strict` 或 `warn` |

两个参数可独立使用，也可组合使用。

---

## 输出场景

### 1. 正常转换成功（无校验参数）

```bash
openapi-to-mcp --input api.json --output mcp.yaml
```

**stdout:**
```
Successfully converted OpenAPI specification to MCP configuration: mcp.yaml
```

**exit code:** `0`

---

### 2. `--validate` 校验失败

```bash
openapi-to-mcp --input api.json --output mcp.yaml --validate
```

**stdout:**
```
Error parsing OpenAPI specification: invalid OpenAPI document: <具体错误描述>
```

**exit code:** `1`

**输出格式:** 单行，前缀固定为 `Error parsing OpenAPI specification: invalid OpenAPI document: `，后跟 kin-openapi 库返回的错误信息。

---

### 3. `--mcp-compat strict` 校验失败

```bash
openapi-to-mcp --input api.json --output mcp.yaml --mcp-compat strict
```

**stdout:**
```
Error: OpenAPI specification contains MCP-incompatible operations:
  [MCP incompatible] uploadFile: request body content type "application/octet-stream" is not supported by MCP (only JSON-serializable inputs are allowed)
  [MCP incompatible] streamEvents: response (200) uses streaming content type "text/event-stream", MCP tool calls are synchronous request-response
  [MCP incompatible] uploadAvatar: request body content type "multipart/form-data" is not supported by MCP (multipart form data cannot be represented as JSON tool arguments)
```

**exit code:** `1`

**输出格式:**
- 第一行固定为 `Error: OpenAPI specification contains MCP-incompatible operations:`
- 后续每行一个 issue，缩进 2 空格，格式为 `  [MCP incompatible] <operationId>: <reason>`
- 如果 operation 没有 operationId，则显示 `<METHOD> <path>`，如 `POST /upload`

---

### 4. `--mcp-compat warn` 有告警

```bash
openapi-to-mcp --input api.json --output mcp.yaml --mcp-compat warn
```

**stdout:**
```
Warning: [MCP incompatible] uploadFile: request body content type "application/octet-stream" is not supported by MCP (only JSON-serializable inputs are allowed)
Warning: [MCP incompatible] streamEvents: response (200) uses streaming content type "text/event-stream", MCP tool calls are synchronous request-response
Warning: [MCP incompatible] uploadAvatar: request body content type "multipart/form-data" is not supported by MCP (multipart form data cannot be represented as JSON tool arguments)

Successfully converted OpenAPI specification to MCP configuration: mcp.yaml
```

**exit code:** `0`

**输出格式:**
- 每个告警一行，前缀固定为 `Warning: `，后跟 `[MCP incompatible] <operationId>: <reason>`
- 告警行与成功信息之间有一个空行
- 最后一行为成功信息

---

### 5. `--mcp-compat warn` 无告警

输出与场景 1 相同。

---

### 6. `--validate` + `--mcp-compat` 组合

执行顺序：先 `--validate`，通过后再 `--mcp-compat`。

- 如果 OAS 校验失败，输出同场景 2，不会执行 MCP 兼容性校验
- 如果 OAS 校验通过，再按场景 3/4 处理 MCP 兼容性

---

## 解析建议

| 判断条件 | 含义 |
|---|---|
| exit code = 0 | 转换成功（可能有 warning） |
| exit code = 1 | 转换失败 |
| 行以 `Warning: ` 开头 | 告警信息，operation 被跳过但转换继续 |
| 行以 `Error` 开头 | 错误信息，转换中止 |
| 包含 `[MCP incompatible]` | MCP 兼容性问题 |
| 包含 `invalid OpenAPI document` | OAS 规范校验问题 |

### 提取 issue 的正则参考

```
# 提取 operationId 和 reason
\[MCP incompatible\] (.+?): (.+)$
```

### reason 中的关键词与前端提示映射

| reason 包含 | 前端可展示为 |
|---|---|
| `content type "application/octet-stream"` | 不支持二进制流上传 |
| `content type "multipart/form-data"` | 不支持文件上传（multipart） |
| `streaming content type "text/event-stream"` | 不支持流式响应（SSE） |
| `content type "application/xml"` 或 `"text/xml"` | 不支持 XML 请求体 |
| `content type` 包含 `image/` `audio/` `video/` | 不支持媒体类型请求体 |
| `format "binary"` | 请求体包含二进制字段 |


---

## 国际化参考：完整消息枚举

以下列出工具所有可能的 stdout 输出消息，供调用方做 i18n 映射。

### Error 消息（exit code = 1）

| 消息模板 | 触发条件 | 变量 |
|---|---|---|
| `Error: input file is required` | 未提供 `--input` | 无 |
| `Error: output file is required` | 未提供 `--output` | 无 |
| `Error: invalid mcp-compat mode "<mode>" (must be 'strict' or 'warn')` | `--mcp-compat` 值非法 | `mode`: 用户输入的值 |
| `Error parsing OpenAPI specification: failed to read OpenAPI file: <detail>` | 文件不存在或无法读取 | `detail`: 系统错误 |
| `Error parsing OpenAPI specification: failed to parse OpenAPI document: <detail>` | JSON/YAML 解析失败 | `detail`: 解析错误 |
| `Error parsing OpenAPI specification: invalid OpenAPI document: <detail>` | `--validate` 校验失败 | `detail`: kin-openapi 校验错误 |
| `Error: OpenAPI specification contains MCP-incompatible operations:` | `--mcp-compat strict` 发现不兼容 | 后跟 issue 列表 |
| `Error converting OpenAPI specification: <detail>` | 转换过程内部错误 | `detail`: 具体错误 |
| `Error creating output directory: <detail>` | 输出目录创建失败 | `detail`: 系统错误 |
| `Error encoding YAML: <detail>` | YAML 编码失败 | `detail`: 编码错误 |
| `Error marshaling MCP configuration: <detail>` | JSON 编码失败 | `detail`: 编码错误 |
| `Error writing MCP configuration: <detail>` | 写文件失败 | `detail`: 系统错误 |

### Warning 消息（exit code = 0）

| 消息模板 | 触发条件 |
|---|---|
| `Warning: [MCP incompatible] <op>: <reason>` | `--mcp-compat warn` 发现不兼容的 operation |

其中 `<op>` 为 operationId 或 `METHOD /path`。

### MCP 兼容性 reason 完整枚举

以下是 `<reason>` 部分所有可能的消息模板：

| reason 模板 | 说明 | 变量 |
|---|---|---|
| `request body content type "<ct>" is not supported by MCP (only JSON-serializable inputs are allowed)` | 请求体使用了不支持的 content type | `ct`: 具体 content type |
| `request body content type "<ct>" is not supported by MCP (multipart form data cannot be represented as JSON tool arguments)` | 请求体使用了 multipart/form-data | `ct`: 具体 content type |
| `response (<code>) uses streaming content type "<ct>", MCP tool calls are synchronous request-response` | 响应使用了流式 content type | `code`: HTTP 状态码, `ct`: content type |
| `request body (<ct>) uses format "binary" which cannot be transmitted as MCP tool input` | 请求体顶层 schema 为 binary | `ct`: content type |
| `request body field "<field>" uses format "binary" which cannot be transmitted as MCP tool input` | 请求体某字段为 binary | `field`: 字段名 |
| `request body field "<field>" is an array of binary items which cannot be transmitted as MCP tool input` | 请求体某字段为 binary 数组 | `field`: 字段名 |
| `request body (<ct>) is an array of binary items which cannot be transmitted as MCP tool input` | 请求体顶层为 binary 数组 | `ct`: content type |

### Success 消息（exit code = 0）

| 消息模板 | 变量 |
|---|---|
| `Successfully converted OpenAPI specification to MCP configuration: <path>` | `path`: 输出文件路径 |
