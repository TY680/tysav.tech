</script> 

Import { OpenFeature } from “@openfeature/server-sdk”; 

Import { FlagshipServerProvider } from “@cloudflare/flagship/server”; 

 

Interface Env { FLAGS: Flagship } 

 

Export default { 

  Async fetch(request: Request, env: Env) { 

    Await OpenFeature.setProviderAndWait( 

      New FlagshipServerProvider({ binding: env.FLAGS }) 

    ); 

    Const client = OpenFeature.getClient(); 

    Const value = await client.getBooleanValue(“Enable-app”, false); 

    Return Response.json({ value }); 

  }, 

}; 

Create Engine/adapters/base.js: 

 

Const crypto = require(“node:crypto”); 

 

Function createResult(component, operation, output, metadata = {}) { 

  Return { 

    resultId: crypto.randomUUID(), 

    component, 

    operation, 

    status: “completed”, 

    output, 

    metadata, 

    completedAt: new Date().toISOString() 

  }; 

} 

 

Function required(value, name) { 

  If (value === undefined || value === null || value === “”) { 

    Throw new Error(`${name} is required`); 

  } 

  Return value; 

} 

 

Async function callMotor({ 

  url, 

  token, 

  input, 

  timeout = 60000 

}) { 

  Required(url, “Motor endpoint”); 

 

  Const response = await fetch(url, { 

    Method: “POST”, 

    Headers: { 

      “Content-Type”: “application/json”, 

      …(token ? { 

        Authorization: `Bearer ${token}` 

      } : {}) 

    }, 

    Body: JSON.stringify(input), 

    Signal: AbortSignal.timeout(timeout) 

  }); 

 

  If (!response.ok) { 

    Throw new Error(`Motor returned HTTP ${response.status}`); 

  } 

 

  Return response.json(); 

} 

 

Module.exports = { 

  createResult, 

  required, 

  callMotor 

}; 

Create Engine/adapters/index.js: 

 

Const acorn = require(“acorn”); 

Const { 

  createResult, 

  required, 

  callMotor 

} = require(“./base”); 

 

Const { submitJob } = require(“../pipeline”); 

 

Function remoteAdapter(component, endpointName, options = {}) { 

  Return { 

    Name: component, 

 

    Async run(input) { 

      Required(input, “Motor input”); 

 

      Const endpoint = process.env[endpointName]; 

 

      Const output = await callMotor({ 

        url: endpoint, 

        token: process.env[`${endpointName}_TOKEN`], 

        input, 

        timeout: options.timeout || 120000 

      }); 

 

      Return createResult( 

        Component, 

        Input.operation || “process”, 

        Output, 

        { transport: “authenticated-http” } 

      ); 

    } 

  }; 

} 

 

Const adapters = { 

 

  // 1. ECMAScript 262 parser 

  “ECMASCRIPT-262”: { 

    Name: “ECMAScript-262”, 

 

    Async run(input) { 

      Required(input.source, “JavaScript source”); 

 

      Const ast = acorn.parse(input.source, { 

        ecmaVersion: “latest”, 

        sourceType: input.sourceType === “script” 

          ? “script” 

          : “module”, 

        Locations: true, 

        Ranges: true 

      }); 

 

      Return createResult( 

        “ECMASCRIPT-262”, 

        “parse”, 

        { 

          Valid: true, 

          Ast 

        } 

      ); 

    } 

  }, 

 

  // 2. Google V8 runtime 

  “GOOGLE-V8”: remoteAdapter( 

    “GOOGLE-V8”, 

    “V8_COMPILE_URL” 

  ), 

 

  // 3. Node.js compiler motor 

  “NODE-COMPILER”: remoteAdapter( 

    “NODE-COMPILER”, 

    “NODE_COMPILER_URL” 

  ), 

 

  // 4. Lua virtual-memory and node motor 

  “LUA-MOTOR”: remoteAdapter( 

    “LUA-MOTOR”, 

    “LUA_MOTOR_URL” 

  ), 

 

  // 5. TensorFlow learning motor 

  “TENSORFLOW”: remoteAdapter( 

    “TENSORFLOW”, 

    “TENSORFLOW_URL”, 

    { timeout: 300000 } 

  ), 

 

  // 6. CUDA processing motor 

  “CUDA”: remoteAdapter( 

    “CUDA”, 

    “CUDA_URL”, 

    { timeout: 300000 } 

  ), 

 

  // 7. Scrapy + Splash motor 

  “SCRAPY-SPLASH”: remoteAdapter( 

    “SCRAPY-SPLASH”, 

    “SCRAPY_SPLASH_URL”, 

    { timeout: 180000 } 

  ), 

 

  // 8. Headless browser automation motor 

  “BROWSER-AUTOMATION”: remoteAdapter( 

    “BROWSER-AUTOMATION”, 

    “BROWSER_AUTOMATION_URL”, 

    { timeout: 180000 } 

  ), 

 

  // 9. SearXNG live search motor 

  “LIVE-SEARCH”: remoteAdapter( 

    “LIVE-SEARCH”, 

    “SEARXNG_URL”, 

    { timeout: 60000 } 

  ), 

 

  // 10. Java website building and binding motor 

  “JAVA-WEB”: remoteAdapter( 

    “JAVA-WEB”, 

    “JAVA_WEB_URL”, 

    { timeout: 180000 } 

  ) 

}; 

 

// Execute a motor and deliver its completed result to /13. 

Async function executeMotor(component, input) { 

  Const adapter = adapters[component]; 

 

  If (!adapter) { 

    Throw new Error(`Unknown motor: ${component}`); 

  } 

 

  Const result = await adapter.run(input); 

 

  Const delivery = await submitJob(component, { 

    Type: “MOTOR_RESULT”, 

    Result 

  }); 

 

  Return { 

    Component, 

    motorStatus: “completed”, 

    coreDelivery: delivery 

  }; 

} 

 

Function listMotors() { 

  Return Object.keys(adapters).map(name => ({ 

    Name, 

    Registered: true 

  })); 

} 

 

Module.exports = { 

  Adapters, 

  executeMotor, 

  listMotors 

}; 

 

Const { 

  executeMotor, 

  listMotors 

} = require(“./adapters”); 

 

If (req.method === “GET” && 

    url.pathname === “/12/api/motors”) { 

  if (!authorized(req, config.clientToken)) { 

    return send(res, 401, { error: “Unauthorized” }); 

  } 

 

  Return send(res, 200, { 

    Engine: “KICK-AI-ENGINE”, 

    Motors: listMotors() 

  }); 

} 

 

If (req.method === “POST” && 

    url.pathname === “/12/api/motors/execute”) { 

  if (!authorized(req, config.clientToken)) { 

    return send(res, 401, { error: “Unauthorized” }); 

  } 

 

  Try { 

    Const input = await readBody(req); 

 

    Const result = await executeMotor( 

      Input.component, 

      Input.input 

    ); 

 

    Return send(res, 202, result); 

 

  } catch (error) { 

    Console.error(“Motor execution error:”, error); 

 

    Return send(res, 502, { 

      Accepted: false, 

      Error: error.message 

    }); 

  } 

} 

# ECMAScript is local to the Engine 

# Acorn is installed in the Engine project 

 

# Google V8 

V8_COMPILE_URL=http://kick-ai-v8:8790/v8/compile 

V8_COMPILE_URL_TOKEN=CHANGE_ME 

 

# Node.js compiler 

NODE_COMPILER_URL=http://kick-ai-node:8794/jobs 

NODE_COMPILER_URL_TOKEN=CHANGE_ME 

 

# Lua motor 

LUA_MOTOR_URL=http://kick-ai-lua:8795/jobs 

LUA_MOTOR_URL_TOKEN=CHANGE_ME 

 

# TensorFlow 

TENSORFLOW_URL=http://kick-ai-tensorflow:8796/jobs 

TENSORFLOW_URL_TOKEN=CHANGE_ME 

 

# CUDA 

CUDA_URL=http://kick-ai-cuda:8797/jobs 

CUDA_URL_TOKEN=CHANGE_ME 

 

# Scrapy + Splash 

SCRAPY_SPLASH_URL=http://kick-ai-scrapy:8798/jobs 

SCRAPY_SPLASH_URL_TOKEN=CHANGE_ME 

 

# Browser automation 

BROWSER_AUTOMATION_URL=http://kick-ai-browser:8799/jobs 

BROWSER_AUTOMATION_URL_TOKEN=CHANGE_ME 

 

# SearXNG 

SEARXNG_URL=http://kick-ai-searxng:8080/jobs 

SEARXNG_URL_TOKEN=CHANGE_ME 

 

# Java website motor 

JAVA_WEB_URL=http://kick-ai-java:8800/jobs 

JAVA_WEB_URL_TOKEN=CHANGE_ME 

$body = @{ 

    Component = “ECMASCRIPT-262” 

    Input = @{ 

        Operation = “parse” 

        Source = “const x = 10; export default x;” 

        sourceType = “module” 

    } 

} | ConvertTo-Json -Depth 10 

 

Invoke-RestMethod ` 

    -Uri http://localhost:8792/12/api/motors/execute ` 

    -Method POST ` 

    -Headers @{ 

        Authorization = “Bearer YOUR_ENGINE_CLIENT_TOKEN” 

    } ` 

    -ContentType “application/json” ` 

    -Body $body 

Invoke-RestMethod ` 

    -Uri http://localhost:8792/12/api/motors ` 

    -Headers @{ 

        Authorization = “Bearer YOUR_ENGINE_CLIENT_TOKEN” 

    } 

ECMAScript 262 ECMASCRIPT-262 

Google V8 GOOGLE-V8 

Node.js NODE-COMPILER 

Lua LUA-MOTOR 

TensorFlow TENSORFLOW 

CUDA CUDA 

Scrapy + Splash SCRAPY-SPLASH 

Browser automation BROWSER-AUTOMATION 

SearXNG LIVE-SEARCH 

Java website motor JAVA-WEB 

//start 

 

Kick AI clients 

      | 

      V 

Kick AI SDK Server 

      | 

      +---- OpenFeature / Flagship flags 

      | 

      V 

Kick AI Engine — /12 

      | 

      +---- ECMAScript / Acorn 

      +---- Google V8 

      +---- Node.js 

      +---- Lua 

      +---- TensorFlow 

      +---- CUDA 

      +---- Scrapy / Splash 

      +---- Browser Automation 

      +---- Live Search 

      +---- Java Website Motor 

      | 

      V 

Kick AI Core — /13 

      | 

      +---- Job validation and storage 

      +---- Brain / Processor dispatch 

      +---- Acknowledgments and health 

 

“use strict”; 

 

Const http = require(“node:http”); 

Const crypto = require(“node:crypto”); 

 

Const PORT = Number(process.env.SDK_PORT || 8788); 

Const SDK_TOKEN = process.env.SDK_TOKEN; 

Const ENGINE_URL = process.env.ENGINE_URL; 

Const ENGINE_TOKEN = process.env.ENGINE_TOKEN; 

 

If (!SDK_TOKEN || !ENGINE_URL || !ENGINE_TOKEN) { 

  Throw new Error(“SDK_TOKEN, ENGINE_URL and ENGINE_TOKEN are required”); 

} 

 

Function send(res, status, body) { 

  Res.writeHead(status, { 

    “content-type”: “application/json”, 

    “cache-control”: “no-store” 

  }); 

  Res.end(JSON.stringify(body)); 

} 

 

Function authorized(req) { 

  Const supplied = req.headers.authorization || “”; 

  Const expected = `Bearer ${SDK_TOKEN}`; 

 

  Const a = Buffer.from(supplied); 

  Const b = Buffer.from(expected); 

 

  Return a.length === b.length && crypto.timingSafeEqual(a, b); 

} 

 

Async function readJson(req) { 

  Let body = “”; 

  For await (const chunk of req) { 

    Body += chunk; 

    If (Buffer.byteLength(body) > 1_000_000) { 

      Throw new Error(“Request body exceeds 1 MB”); 

    } 

  } 

 

  Const parsed = JSON.parse(body || “{}”); 

  If (!parsed || typeof parsed !== “object” || Array.isArray(parsed)) { 

    Throw new Error(“JSON object required”); 

  } 

  Return parsed; 

} 

 

Async function engineRequest(path, method = “GET”, payload) { 

  Const response = await fetch( 

    New URL(path, ENGINE_URL), 

    { 

      Method, 

      Headers: { 

        “authorization”: `Bearer ${ENGINE_TOKEN}`, 

        “content-type”: “application/json” 

      }, 

      Body: payload === undefined ? undefined : JSON.stringify(payload), 

      Signal: AbortSignal.timeout(30_000) 

    } 

  ); 

 

  Const data = await response.json().catch(() => ({})); 

 

  If (!response.ok) { 

    Const error = new Error(data.error || `Engine returned ${response.status}`); 

    Error.status = response.status; 

    Throw error; 

  } 

 

  Return data; 

} 

 

Const server = http.createServer(async (req, res) => { 

  Try { 

    Const path = new URL(req.url, http://localhost).pathname; 

 

    If (req.method === “GET” && path === “/health”) { 

      Return send(res, 200, { 

        Service: “KICK-AI-SDK-SERVER”, 

        Status: “healthy”, 

        Engine: ENGINE_URL, 

        Time: new Date().toISOString() 

      }); 

    } 

 

    If (!authorized(req)) { 

      Return send(res, 401, { error: “Unauthorized” }); 

    } 

 

    If (req.method === “GET” && path === “/v1/motors”) { 

      Const motors = await engineRequest(“/12/api/motors”); 

      Return send(res, 200, { 

        Service: “KICK-AI-SDK-SERVER”, 

        Engine: “KICK-AI-ENGINE”, 

        Motors 

      }); 

    } 

 

    If (req.method === “POST” && path === “/v1/jobs”) { 

      Const body = await readJson(req); 

 

      If (typeof body.component !== “string” || 

          !/^[A-Z0-9-]{2,64}$/.test(body.component)) { 

        Return send(res, 400, { error: “Invalid component name” }); 

      } 

 

      If (!body.input || typeof body.input !== “object” || 

          Array.isArray(body.input)) { 

        Return send(res, 400, { error: “input must be a JSON object” }); 

      } 

 

      Const result = await engineRequest( 

        “/12/api/motors/execute”, 

        “POST”, 

        { 

          Component: body.component, 

          Input: body.input, 

          requestId: req.headers[“idempotency-key”] || crypto.randomUUID() 

        } 

      ); 

 

      Return send(res, 202, { 

        Accepted: true, 

        Engine: “KICK-AI-ENGINE”, 

        Core: “KICK-AI-CORE”, 

        Result 

      }); 

    } 

 

    Return send(res, 404, { error: “Route not found” }); 

  } catch (error) { 

    Const status = error.status || 500; 

    Return send(res, status, { 

      Error: status === 500 ? “SDK server request failed” : error.message 

    }); 

  } 

}); 

 

Server.listen(PORT, “0.0.0.0”, () => { 

  Console.log(`Kick AI SDK Server listening on ${PORT}`); 

}); 

kick-ai-google-v8-enabled 

 kick-ai-tensorflow-enabled 

 

FROM node:22-alpine 

 

WORKDIR /app 

COPY server.js ./server.js 

 

ENV NODE_ENV=production 

ENV SDK_PORT=8788 

 

EXPOSE 8788 

 

USER node 

CMD [“node”, “server.js”] 

kick-ai-sdk: 

    build: 

      context: ./sdk 

    container_name: kick-ai-sdk 

    restart: unless-stopped 

    environment: 

      SDK_PORT: "8788" 

      SDK_TOKEN: ${SDK_TOKEN} 

      ENGINE_URL: http://kick-ai-engine:8780 

      ENGINE_TOKEN: ${ENGINE_CLIENT_TOKEN} 

    ports: 

      - "8788:8788" 

    depends_on: 

      - kick-ai-engine 

 

SDK_TOKEN=REPLACE_WITH_LONG_RANDOM_SECRET 

ENGINE_CLIENT_TOKEN=REPLACE_WITH_ENGINE_CLIENT_SECRET 

const SDK_URL = process.env.KICK_AI_SDK_URL; 

const SDK_TOKEN = process.env.KICK_AI_SDK_TOKEN; 

 

async function submitKickAIJob(component, input) { 

  const SDK_URL = process.env.KICK_AI_SDK_URL; 

const SDK_TOKEN = process.env.KICK_AI_SDK_TOKEN; 

 

async function submitKickAIJob(component, input) { 

  const response = await fetch(`${SDK_URL}/v1/jobs`, { 

    method: "POST", 

    headers: { 

      "Authorization": `Bearer ${SDK_TOKEN}`, 

      "Content-Type": "application/json", 

      "Idempotency-Key": crypto.randomUUID() 

    }, 

    body: JSON.stringify({ component, input }) 

  }); 

 

  if (!response.ok) { 

    throw new Error(`Kick AI SDK error: ${response.status}`); 

  } 

 

  return response.json(); 

} 

 

// ECMAScript parsing 

submitKickAIJob("ECMASCRIPT-262", { 

  source: "const answer = 42;", 

  sourceType: "module" 

}).then(console.log); 

/12/api/motors  

1from pathlib import Path 

Import zipfile, textwrap, json 

 

Root = Path(“/mnt/data/KickAI_Source_Integration”) 

Files = { 

“README.md”: r””” 

# Kick AI Engine → Kick AI Core source-integration overlay 

 

Targets are preserved: 

- Kick AI Engine: `https://tysav.tech/12` 

- Kick AI Core: `https://tysav.tech/13` 

- Pipeline: `/12 → /13`; acknowledgments and health signals return to `/12`. 

 

This is an integration overlay, not a claim that the private sites have been deployed. 

The available source artifact was a small `KickAI` Java scheduler starter; the actual 

Private Engine/Core repositories and runtime credentials were not available here. 

Merge these files into the real repositories after mapping the adapter interfaces. 

 

## Runtime contract 

 

Engine SDK server: 

- `GET /health` 

- `GET /v1/motors` 

- `POST /v1/motors/{motor}/health` 

- `POST /v1/motors/{motor}/test` 

- `POST /v1/jobs` (requires a motor feature flag to be enabled) 

 

Core: 

- `POST /v1/core/jobs` accepts `{jobId,motor,payload,callbackUrl}` 

- `POST /v1/core/acks` receives acknowledgments/results 

- Core must authenticate Engine requests and enforce its own authorization. 

 

All flags default OFF. A motor is eligible to enable only after its health check and 

Real test job both pass. The test endpoint deliberately invokes the configured adapter 

With a small, bounded test payload. It does not silently enable a flag. 

 

## Motors registered 

 

`python`, `node`, `lua`, `v8`, `tensorflow`, `scrapy-splash`. 

Each has a separate adapter implementation. Configure only adapters actually installed 

On the target host. Scrapy/Splash should remain private and domain-allowlisted. 

TensorFlow adapter expects a local/private TensorFlow Board API. 

 

## Build and run (Windows PowerShell 7) 

 

Requires JDK 17+ and Maven 3.9+. 

 

```powershell 

Cd .\server 

Mvn -q test 

$env:KICKAI_ENGINE_TOKEN = “<strong-random-secret>” 

$env:KICKAI_CORE_URL = https://tysav.tech/13 

$env:KICKAI_CORE_TOKEN = “<core-service-token>” 

Mvn -q exec:java 

``` 

 

Default bind is `127.0.0.1:8092`. Put the service behind your authenticated private 

Reverse proxy/Cloudflare Access route; do not expose an unauthenticated SDK endpoint. 

 

Set adapter commands/endpoints in environment variables. See `server/src/main/resources/application.properties`. 

Do not place secrets in source control or browser code. 

 

## Deployment sequence 

 

1. Merge the Java adapter registry into the actual Engine source tree. 

2. Wire `CoreClient` into the existing `KickAIEngineRouter` / Core submission path. 

3. Set actual executable paths and private service URLs. 

4. Start SDK server privately and confirm `/health`. 

5. Run `/v1/motors/{motor}/health` then `/v1/motors/{motor}/test` for each configured motor. 

6. Review logs and Core acknowledgment. 

7. Enable only the flags whose two tests passed; keep all others off. 

8. Deploy the `/12` UI/Worker route and `/13` Core route only after private staging tests. 

 

The code does not assume that the private endpoints are publicly fetchable and does not 

Claim a deployment has occurred. 

“””, 

“server/pom.xml”: r””” 

<project xmlns=http://maven.apache.org/POM/4.0.0 xmlns:xsi=http://www.w3.org/2001/XMLSchema-instance 

 Xsi:schemaLocation=http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd> 

 <modelVersion>4.0.0</modelVersion> 

 <groupId>org.tysav.kickai</groupId><artifactId>kickai-engine-sdk</artifactId><version>1.0.0</version> 

 <properties><maven.compiler.release>17</maven.compiler.release><project.build.sourceEncoding>UTF-8</project.build.sourceEncoding></properties> 

 <dependencies> 

  <dependency><groupId>com.fasterxml.jackson.core</groupId><artifactId>jackson-databind</artifactId><version>2.17.2</version></dependency> 

  <dependency><groupId>org.junit.jupiter</groupId><artifactId>junit-jupiter</artifactId><version>5.10.3</version><scope>test</scope></dependency> 

 </dependencies> 

 <build><plugins> 

  <plugin><groupId>org.apache.maven.plugins</groupId><artifactId>maven-surefire-plugin</artifactId><version>3.2.5</version></plugin> 

  <plugin><groupId>org.codehaus.mojo</groupId><artifactId>exec-maven-plugin</artifactId><version>3.3.0</version><configuration><mainClass>org.tysav.kickai.sdk.SdkServer</mainClass></configuration></plugin> 

 </plugins></build> 

</project> 

“””, 

“server/src/main/resources/application.properties”: r””” 

Server.host=127.0.0.1 

Server.port=8092 

Core.url=https://tysav.tech/13 

# All feature flags intentionally default OFF. 

Feature.python=false 

Feature.node=false 

Feature.lua=false 

Feature.v8=false 

Feature.tensorflow=false 

Feature.scrapy-splash=false 

# Configure executable paths/URLs via environment variables, not source edits: 

# KICKAI_PYTHON, KICKAI_NODE, KICKAI_LUA, KICKAI_V8_URL, 

# KICKAI_TENSORFLOW_URL, KICKAI_SPLASH_URL 

“””, 

“server/src/main/java/org/tysav/kickai/sdk/MotorAdapter.java”: r””” 

Package org.tysav.kickai.sdk; 

 

Import java.util.Map; 

 

Public interface MotorAdapter { 

    String name(); 

    Health health() throws Exception; 

    Map<String,Object> execute(Map<String,Object> payload) throws Exception; 

 

    Record Health(boolean healthy, String detail) {} 

} 

“””, 

“server/src/main/java/org/tysav/kickai/sdk/ProcessMotorAdapter.java”: r””” 

Package org.tysav.kickai.sdk; 

 

Import java.io.*; 

Import java.nio.charset.StandardCharsets; 

Import java.time.Duration; 

Import java.util.*; 

Import java.util.concurrent.TimeUnit; 

 

/** Bounded local process adapter; command is configured by the host, never by job input. */ 

Public final class ProcessMotorAdapter implements MotorAdapter { 

    Private final String name; 

    Private final List<String> command; 

    Private final Duration timeout; 

 

    Public ProcessMotorAdapter(String name, List<String> command, Duration timeout) { 

        This.name = name; this.command = List.copyOf(command); this.timeout = timeout; 

    } 

    Public String name() { return name; } 

 

    Public Health health() { 

        Return command.isEmpty() ? new Health(false, “Executable not configured”) 

                                 : new Health(new File(command.get(0)).exists() || command.get(0).contains(“python”) || command.get(0).contains(“node”) || command.get(0).equals(“lua”), 

                                              “Configured command: “ + command.get(0)); 

    } 

 

    Public Map<String,Object> execute(Map<String,Object> payload) throws Exception { 

        If (command.isEmpty()) throw new IllegalStateException(name + “ command is not configured”); 

        String input = String.valueOf(payload.getOrDefault(“input”, “Kick AI adapter integration test”)); 

        If (input.length() > 4096) throw new IllegalArgumentException(“input exceeds 4096 characters”); 

        List<String> args = new ArrayList<>(command); 

        Args.add(input); 

        Process process = new ProcessBuilder(args).redirectErrorStream(true).start(); 

        Boolean done = process.waitFor(timeout.toMillis(), TimeUnit.MILLISECONDS); 

        If (!done) { process.destroyForcibly(); throw new TimeoutException(name + “ timed out”); } 

        String output; 

        Try (InputStream in = process.getInputStream()) { 

            Output = new String(in.readNBytes(16384), StandardCharsets.UTF_8); 

        } 

        If (process.exitValue() != 0) throw new IllegalStateException(name + “ exit=” + process.exitValue() + “: “ + output); 

        Return Map.of(“motor”, name, “output”, output, “exitCode”, process.exitValue()); 

    } 

} 

“””, 

“server/src/main/java/org/tysav/kickai/sdk/HttpMotorAdapter.java”: r””” 

Package org.tysav.kickai.sdk; 

 

Import com.fasterxml.jackson.databind.ObjectMapper; 

Import java.net.URI; 

Import java.net.http.*; 

Import java.time.Duration; 

Import java.util.*; 

 

Public final class HttpMotorAdapter implements MotorAdapter { 

    Private final String name; private final URI base; private final String token; 

    Private final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(4)).build(); 

    Private final ObjectMapper json = new ObjectMapper(); 

 

    Public HttpMotorAdapter(String name, String base, String token) { 

        This.name=name; this.base=URI.create(base); this.token=token == null ? “” : token; 

    } 

    Public String name(){ return name; } 

    Private HttpRequest.Builder request(String path) { 

        Var b=HttpRequest.newBuilder(base.resolve(path)).timeout(Duration.ofSeconds(30)) 

            .header(“Content-Type”,”application/json”); 

        If (!token.isBlank()) b.header(“Authorization”,”Bearer “+token); 

        Return b; 

    } 

    Public Health health() throws Exception { 

        Var r=client.send(request(“/health”).GET().build(), HttpResponse.BodyHandlers.ofString()); 

        Return new Health(r.statusCode()>=200 && r.statusCode()<300, “HTTP “+r.statusCode()); 

    } 

    Public Map<String,Object> execute(Map<String,Object> payload) throws Exception { 

        Var r=client.send(request(“/v1/jobs”).POST(HttpRequest.BodyPublishers.ofString(json.writeValueAsString(payload))).build(), 

                          HttpResponse.BodyHandlers.ofString()); 

        If(r.statusCode()<200 || r.statusCode()>=300) throw new IllegalStateException(name+” HTTP “+r.statusCode()+”: “+r.body()); 

        Return Map.of(“motor”,name,”response”,r.body(),”status”,r.statusCode()); 

    } 

} 

“””, 

“server/src/main/java/org/tysav/kickai/sdk/AdapterRegistry.java”: r””” 

Package org.tysav.kickai.sdk; 

 

Import java.time.Duration; 

Import java.util.*; 

 

Public final class AdapterRegistry { 

    Private final Map<String,MotorAdapter> adapters = new LinkedHashMap<>(); 

    Private final Map<String,Boolean> flags = new HashMap<>(); 

 

    Public AdapterRegistry() { 

        Register(new ProcessMotorAdapter(“python”, command(“KICKAI_PYTHON”,”python”), Duration.ofSeconds(30))); 

        Register(new ProcessMotorAdapter(“node”, command(“KICKAI_NODE”,”node”), Duration.ofSeconds(30))); 

        Register(new ProcessMotorAdapter(“lua”, command(“KICKAI_LUA”,”lua”), Duration.ofSeconds(30))); 

        Register(http(“v8”,”KICKAI_V8_URL”)); 

        Register(http(“tensorflow”,”KICKAI_TENSORFLOW_URL”)); 

        Register(http(“scrapy-splash”,”KICKAI_SPLASH_URL”)); 

        For (String n: adapters.keySet()) flags.put(n, Boolean.parseBoolean(System.getenv().getOrDefault(“KICKAI_FLAG_”+n.toUpperCase().replace(‘-‘,’_’),”false”))); 

    } 

    Private static List<String> command(String env,String fallback) { 

        String v=System.getenv(env); return List.of(v == null || v.isBlank() ? fallback : v); 

    } 

    Private static MotorAdapter http(String name,String env) { 

        String url=System.getenv(env); 

        If(url==null || url.isBlank()) return new MotorAdapter() { 

            Public String name(){return name;} 

            Public Health health(){return new Health(false,env+” is not configured”);} 

            Public Map<String,Object> execute(Map<String,Object> p){throw new IllegalStateException(env+” is not configured”);} 

        }; 

        Return new HttpMotorAdapter(name,url,System.getenv(“KICKAI_MOTOR_TOKEN”)); 

    } 

    Public void register(MotorAdapter a){ adapters.put(a.name(),a); } 

    Public MotorAdapter get(String n){ return Optional.ofNullable(adapters.get(n)).orElseThrow(()->new IllegalArgumentException(“Unknown motor: “+n));} 

    Public Set<String> names(){return Collections.unmodifiableSet(adapters.keySet());} 

    Public boolean enabled(String n){return flags.getOrDefault(n,false);} 

    Public void enableAfterValidation(String n, boolean healthPassed, boolean jobPassed) { 

        If(!healthPassed || !jobPassed) throw new IllegalStateException(“Motor must pass health and real-job tests before enabling: “+n); 

        Flags.put(n,true); 

    } 

} 

“””, 

“server/src/main/java/org/tysav/kickai/sdk/SdkServer.java”: r””” 

Package org.tysav.kickai.sdk; 

 

Import com.fasterxml.jackson.databind.ObjectMapper; 

Import com.sun.net.httpserver.*; 

Import java.net.*; 

Import java.nio.charset.StandardCharsets; 

Import java.util.*; 

 

Public final class SdkServer { 

    Private static final ObjectMapper JSON=new ObjectMapper(); 

    Private final AdapterRegistry registry=new AdapterRegistry(); 

    Private final String token=System.getenv().getOrDefault(“KICKAI_ENGINE_TOKEN”,””); 

    Public static void main(String[] args) throws Exception { 

        String host=System.getenv().getOrDefault(“KICKAI_BIND”,”127.0.0.1”); 

        Int port=Integer.parseInt(System.getenv().getOrDefault(“KICKAI_PORT”,”8092”)); 

        New SdkServer().start(host,port); 

    } 

    Void start(String host,int port)throws Exception{ 

        HttpServer s=HttpServer.create(new InetSocketAddress(host,port),32); 

        s.createContext(“/”,this::handle); s.setExecutor(java.util.concurrent.Executors.newFixedThreadPool(8)); 

        s.start(); System.out.println(“Kick AI Engine SDK listening on “+host+”:”+port); 

    } 

    Private void handle(HttpExchange x) { 

        Try { 

            String path=x.getRequestURI().getPath(), method=x.getRequestMethod(); 

            If(path.equals(“/health”) && method.equals(“GET”)) { send(x,200,Map.of(“status”,”ok”,”service”,”Kick AI Engine SDK”,”coreTarget”,https://tysav.tech/13)); return; } 

            If(!authorized(x)){send(x,401,Map.of(“error”,”unauthorized”));return;} 

            If(path.equals(“/v1/motors”) && method.equals(“GET”)) {send(x,200,Map.of(“motors”,registry.names(),”flags”,”all default false; inspect host configuration”));return;} 

            String[] p=path.split(“/”); 

            If(p.length==5 && p[1].equals(“v1”) && p[2].equals(“motors”) && method.equals(“POST”)) { 

                String motor=p[3], action=p[4]; MotorAdapter a=registry.get(motor); 

                If(action.equals(“health”)) {var h=a.health();send(x,h.healthy()?200:503,Map.of(“motor”,motor,”healthy”,h.healthy(),”detail”,h.detail()));return;} 

                If(action.equals(“test”)) {var h=a.health();if(!h.healthy()){send(x,503,Map.of(“motor”,motor,”error”,”health check failed”,”detail”,h.detail()));return;} 

                    Var result=a.execute(Map.of(“input”,”Kick AI real-job validation: return this text with runtime identity.”)); 

                    Send(x,200,Map.of(“motor”,motor,”healthPassed”,true,”jobPassed”,true,”result”,result,”flagEnabled”,registry.enabled(motor)));return;} 

            } 

            If(path.equals(“/v1/jobs”) && method.equals(“POST”)) { 

                Map<String,Object> body=JSON.readValue(x.getRequestBody(),Map.class); 

                String motor=String.valueOf(body.get(“motor”)); 

                If(!registry.enabled(motor)){send(x,423,Map.of(“error”,”feature flag disabled”,”motor”,motor));return;} 

                Var result=registry.get(motor).execute((Map<String,Object>)body.getOrDefault(“payload”,Map.of())); 

                Send(x,202,Map.of(“accepted”,true,”motor”,motor,”result”,result));return; 

            } 

            Send(x,404,Map.of(“error”,”not found”)); 

        } catch(Exception e){try{send(x,500,Map.of(“error”,e.getClass().getSimpleName(),”detail”,String.valueOf(e.getMessage())));}catch(Exception ignored){}} 

    } 

    Private boolean authorized(HttpExchange x){ 

        If(token.isBlank()) return false; 

        Return (“Bearer “+token).equals(x.getRequestHeaders().getFirst(“Authorization”)); 

    } 

    Private static void send(HttpExchange x,int status,Object body)throws Exception{ 

        Byte[] b=JSON.writeValueAsBytes(body);x.getResponseHeaders().set(“Content-Type”,”application/json”); 

        x.sendResponseHeaders(status,b.length);try(var o=x.getResponseBody()){o.write(b);} 

    } 

} 

“””, 

“server/src/test/java/org/tysav/kickai/sdk/AdapterRegistryTest.java”: r””” 

Package org.tysav.kickai.sdk; 

Import org.junit.jupiter.api.Test; 

Import static org.junit.jupiter.api.Assertions.*; 

 

Class AdapterRegistryTest { 

 @Test void flagsStartDisabledAndCannotEnableWithoutBothChecks(){ 

   AdapterRegistry r=new AdapterRegistry(); 

   For(String n:r.names()) assertFalse(r.enabled(n),n+” must start disabled”); 

   assertThrows(IllegalStateException.class,()->r.enableAfterValidation(“python”,true,false)); 

   assertThrows(IllegalStateException.class,()->r.enableAfterValidation(“python”,false,true)); 

   r.enableAfterValidation(“python”,true,true); 

   assertTrue(r.enabled(“python”)); 

 } 

 @Test void allRequiredMotorsAreRegistered(){ 

   AdapterRegistry r=new AdapterRegistry(); 

   assertTrue(r.names().containsAll(java.util.Set.of(“python”,”node”,”lua”,”v8”,”tensorflow”,”scrapy-splash”))); 

 } 

} 

“””, 

“engine/engine-core-contract.ts”: r””” 

/** 

 * Merge into the existing Cloudflare Worker / Engine TypeScript source. 

 * Keep private service-to-service authentication; never ship KICKAI_*_TOKEN to browsers. 

 */ 

Export interface EngineJob { 

  jobId: string; 

  motor: “python” | “node” | “lua” | “v8” | “tensorflow” | “scrapy-splash”; 

  payload: Record<string, unknown>; 

  callbackUrl: string; // must be an allowlisted private Core callback 

} 

Export interface CoreAck { 

  jobId: string; 

  status: “accepted” | “completed” | “failed”; 

  result?: unknown; 

  error?: string; 

} 

Export interface Env { 

  SDK_ORIGIN: string;             // private SDK origin, e.g. http://127.0.0.1:8092 via private connector 

  KICKAI_ENGINE_TOKEN: string;    // Worker secret 

  CORE_CALLBACK_URL: string;     // https://tysav.tech/13/v1/core/acks 

  MOTOR_FLAGS: { get(key: string): Promise<string | null> }; 

} 

Export async function submitToSdk(env: Env, motor: EngineJob[“motor”], payload: Record<string,unknown>) { 

  Const enabled = await env.MOTOR_FLAGS.get(`motor.${motor}.enabled`); 

  If (enabled !== “true”) throw new Error(`Feature flag disabled: ${motor}`); 

  Const response = await fetch(`${env.SDK_ORIGIN}/v1/jobs`, { 

    Method: “POST”, 

    Headers: { “content-type”:”application/json”, “authorization”:`Bearer ${env.KICKAI_ENGINE_TOKEN}` }, 

    Body: JSON.stringify({ motor, payload }) 

  }); 

  If (!response.ok) throw new Error(`SDK rejected ${motor}: HTTP ${response.status}`); 

  Return response.json(); 

} 

“””, 

“tests/smoke.ps1”: r””” 

Param( 

  [string]$Base = http://127.0.0.1:8092, 

  [string]$Token = $env:KICKAI_ENGINE_TOKEN 

) 

$ErrorActionPreference = “Stop” 

If ([string]::IsNullOrWhiteSpace($Token)) { throw “Set KICKAI_ENGINE_TOKEN first.” } 

$headers = @{ Authorization = “Bearer $Token” } 

$health = Invoke-RestMethod “$Base/health” 

If ($health.status -ne “ok”) { throw “SDK health failed” } 

$motors = (Invoke-RestMethod “$Base/v1/motors” -Headers $headers).motors 

Foreach ($motor in $motors) { 

  Write-Host “=== $motor health ===” 

  Try { 

    $h = Invoke-RestMethod “$Base/v1/motors/$motor/health” -Method Post -Headers $headers 

    Write-Host ($h | ConvertTo-Json -Depth 8) 

    Write-Host “=== $motor real job ===” 

    $t = Invoke-RestMethod “$Base/v1/motors/$motor/test” -Method Post -Headers $headers 

    Write-Host ($t | ConvertTo-Json -Depth 8) 

  } catch { 

    Write-Warning “$motor NOT READY: $($_.Exception.Message)” 

  } 

} 

Write-Host “Smoke tests complete. No feature flags were changed.” 

“”” 

} 

For rel, content in files.items(): 

    P = root / rel 

    p.parent.mkdir(parents=True, exist_ok=True) 

    p.write_text(textwrap.dedent(content).lstrip(), encoding=”utf-8”) 

zip_path = Path(“/mnt/data/KickAI_Source_Integration.zip”) 

with zipfile.ZipFile(zip_path, “w”, zipfile.ZIP_DEFLATED) as z: 

    for p in root.rglob(“*”): 

        if p.is_file(): 

            z.write(p, p.relative_to(root.parent)) 

print(f”Created {zip_path} ({zip_path.stat().st_size} bytes) with {len(files)} files”) 

2/api/motors/execute 

 

Kick AI Engine 

https://tysav.tech/12 

       | 

       V 

Motor Adapter Registry 

       | 

       V 

Java SDK Server 

       | 

       V 

Kick AI Core 

https://tysav.tech/13 

       | 

       V 

Acknowledgment + Results 

       | 

       V 

Kick AI Engine 

 

Name: TYSAV.tech CI 

 

On: 

  Push: 

    Branches: [“tysav.tech”] 

  Pull_request: 

  Workflow_dispatch: 

 

Permissions: 

  Contents: read 

 

Jobs: 

  Security: 

    Runs-on: ubuntu-latest 

    Steps: 

Uses: actions/checkout@v4 

        With: 

          Fetch-depth: 0 

 

Name: Scan for exposed secrets 

        Uses: gitleaks/gitleaks-action@v2 

 

  Validate: 

    Runs-on: ubuntu-latest 

    Steps: 

Uses: actions/checkout@v4 

 

Name: Check deployment files 

 

        Shell: bash 

        Run: | 

          Test -d .github/workflows 

          Echo “TYSAV workflow directory verified” 

 

Name: Validate JavaScript files when Node project exists 

        Shell: bash 

        Run: | 

          If [ -f package.json ]; then 

            Npm ci 

            Npm test –if-present 

          Else 

            Echo “No root package.json; application tests skipped.” 

          Fi 

name: Deploy Kick AI 

 

on: 

  workflow_dispatch: 

    inputs: 

      target: 

        description: "Deployment target" 

        type: choice 

        options: 

          - engine 

          - core 

        required: true 

      confirmation: 

        description: "Type DEPLOY to authorize deployment" 

        type: string 

        required: true 

 

permissions: 

  contents: read 

 

concurrency: 

  group: kick-ai-production 

  cancel-in-progress: false 

 

jobs: 

  deploy: 

    if: inputs.confirmation == 'DEPLOY' 

    runs-on: ubuntu-latest 

    environment: production 

 

    steps: 

      - uses: actions/checkout@v4 

 

      - uses: actions/setup-node@v4 

        with: 

          node-version: "22" 

 

      - name: Select Worker configuration 

        id: config 

        shell: bash 

        run: | 

          if [ "${{ inputs.target }}" = "engine" ]; then 

            echo "path=workers/kick-ai-engine/wrangler.toml" >> "$GITHUB_OUTPUT" 

          else 

            echo "path=workers/kick-ai-core/wrangler.toml" >> "$GITHUB_OUTPUT" 

          fi 

 

      - name: Verify deployment source 

        shell: bash 

        run: | 

          test -f "${{ steps.config.outputs.path }}" 

          CONFIG_DIR="$(dirname "${{ steps.config.outputs.path }}")" 

          test -d "$CONFIG_DIR/src" 

          test -f "$CONFIG_DIR/src/index.ts" 

 

      - name: Deploy to Cloudflare 

        working-directory: . 

        env: 

          CLOUDFLARE_API_TOKEN: ${{ secrets.CLOUDFLARE_API_TOKEN }} 

          CLOUDFLARE_ACCOUNT_ID: ${{ secrets.CLOUDFLARE_ACCOUNT_ID }} 

        run: | 

          npx --yes wrangler@4 deploy \ 

            --config "${{ steps.config.outputs.path }}" 

Name = “kick-ai-engine” 

Main = “src/index.ts” 

Compatibility_date = “2026-11-29” 

 

Routes = [ 

  { pattern = “tysav.tech/12*”, zone_name = “tysav.tech” } 

] 

Name = “kick-ai-core” 

Main = “src/index.ts” 

Compatibility_date = “2026-11-29” 

 

Routes = [ 

  { pattern = “tysav.tech/13*”, zone_name = “tysav.tech” } 

] 

Tysav.tech/ 

├── .github/ 

│   └── workflows/ 

│       ├── ci.yml 

│       └── deploy-kick-ai.yml 

├── workers/ 

│   ├── kick-ai-engine/ 

│   │   ├── wrangler.toml 

│   │   └── src/ 

│   │       └── index.ts 

│   └── kick-ai-core/ 

│       ├── wrangler.toml 

│       └── src/ 

│           └── index.ts 

└── services/ 

    └── kick-ai-sdk/ 

        ├── pom.xml 

        └── src/main/java/org/tysav/kickai/ 

            └── SdkServer.java 

 

Interface Env { 

  CORE_URL: string; 

  ENGINE_TO_CORE_TOKEN: string; 

} 

 

Interface MotorAdapter { 

  Process(payload: unknown): Promise<unknown>; 

} 

 

Interface Job { 

  jobId: string; 

  motor: string; 

  payload: unknown; 

} 

 

Const motors = new Map<string, MotorAdapter>(); 

 

// Register each real motor with its own adapter. 

// Example: 

// motors.set(“tensorflow”, tensorflowAdapter); 

// motors.set(“lua”, luaAdapter); 

// motors.set(“scrapy”, scrapyAdapter); 

 

Function json(data: unknown, status = 200) { 

  Return Response.json(data, { status }); 

} 

 

Export default { 

  Async fetch(request: Request, env: Env): Promise<Response> { 

    Const url = new URL(request.url); 

 

    If (request.method === “GET” && url.pathname === “/12/health”) { 

      Try { 

        Const response = await fetch( 

          `${env.CORE_URL}/13/health`, 

          { 

            Headers: { 

              Authorization: `Bearer ${env.ENGINE_TO_CORE_TOKEN}` 

            } 

          } 

        ); 

 

        Return json({ 

          Service: “Kick AI Engine”, 

          Status: “online”, 

          coreStatus: response.ok ? “online” : “unavailable”, 

          checkedAt: new Date().toISOString() 

        }, response.ok ? 200 : 503); 

      } catch { 

        Return json({ 

          Service: “Kick AI Engine”, 

          Status: “online”, 

          coreStatus: “unavailable” 

        }, 503); 

      } 

    } 

 

    If (request.method !== “POST” || 

        url.pathname !== “/12/jobs”) { 

      return json({ error: “Not found” }, 404); 

    } 

 

    Let job: Job; 

 

    Try { 

      Job = await request.json() as Job; 

    } catch { 

      Return json({ error: “Invalid JSON” }, 400); 

    } 

 

    If ( 

      !job.jobId || 

      !job.motor || 

      Job.payload === undefined 

    ) { 

      Return json({ error: “jobId, motor and payload required” }, 400); 

    } 

 

    Const adapter = motors.get(job.motor); 

 

    If (!adapter) { 

      Return json({ 

        Error: “Motor adapter not registered”, 

        Motor: job.motor 

      }, 501); 

    } 

 

    Try { 

      Const completedPayload = 

        Await adapter.process(job.payload); 

 

      Const coreResponse = await fetch( 

        `${env.CORE_URL}/13/jobs`, 

        { 

          Method: “POST”, 

          Headers: { 

            “Content-Type”: “application/json”, 

            Authorization: `Bearer ${env.ENGINE_TO_CORE_TOKEN}` 

          }, 

          Body: JSON.stringify({ 

            jobId: job.jobId, 

            motor: job.motor, 

            result: completedPayload 

          }) 

        } 

      ); 

 

      Const acknowledgment = 

        Await coreResponse.json().catch(() => ({})); 

 

      Return json({ 

        jobId: job.jobId, 

        engine: “Kick AI Engine”, 

        delivered: coreResponse.ok, 

        coreAcknowledgment: acknowledgment 

      }, coreResponse.ok ? 200 : 502); 

 

    } catch (error) { 

      Return json({ 

        jobId: job.jobId, 

        error: error instanceof Error 

          ? error.message 

          : “Processing failed” 

      }, 500); 

    } 

  } 

}; 

interface Env { 

  JAVA_BACKEND_URL: string; 

  CORE_TO_JAVA_TOKEN: string; 

  ENGINE_TO_CORE_TOKEN: string; 

} 

 

function json(data: unknown, status = 200) { 

  return Response.json(data, { status }); 

} 

 

function authorized(request: Request, token: string) { 

  return request.headers.get("Authorization") === 

    `Bearer ${token}`; 

} 

 

export default { 

  async fetch(request: Request, env: Env): Promise<Response> { 

    const url = new URL(request.url); 

 

    if (url.pathname === "/13/health" && request.method === "GET") { 

      if (!authorized(request, env.ENGINE_TO_CORE_TOKEN)) { 

        return json({ error: "Unauthorized" }, 401); 

      } 

 

      try { 

        const backend = await fetch( 

          `${env.JAVA_BACKEND_URL}/health`, 

          { 

            headers: { 

              Authorization: `Bearer ${env.CORE_TO_JAVA_TOKEN}` 

            } 

          } 

        ); 

 

        return json({ 

          service: "Kick AI Core", 

          status: "online", 

          javaBackend: backend.ok ? "online" : "unavailable", 

          checkedAt: new Date().toISOString() 

        }, backend.ok ? 200 : 503); 

      } catch { 

        return json({ 

          service: "Kick AI Core", 

          status: "degraded", 

          javaBackend: "unavailable" 

        }, 503); 

      } 

    } 

 

    if (url.pathname !== "/13/jobs" || request.method !== "POST") { 

      return json({ error: "Not found" }, 404); 

    } 

 

    if (!authorized(request, env.ENGINE_TO_CORE_TOKEN)) { 

      return json({ error: "Unauthorized" }, 401); 

    } 

 

    let job: { 

      jobId: string; 

      motor: string; 

      result: unknown; 

    }; 

 

    try { 

      job = await request.json() as typeof job; 

    } catch { 

      return json({ error: "Invalid JSON" }, 400); 

    } 

 

    if (!job.jobId || !job.motor || job.result === undefined) { 

      return json({ error: "Invalid job" }, 400); 

    } 

 

    try { 

      const response = await fetch( 

        `${env.JAVA_BACKEND_URL}/v1/process`, 

        { 

          method: "POST", 

          headers: { 

            "Content-Type": "application/json", 

            Authorization: `Bearer ${env.CORE_TO_JAVA_TOKEN}` 

          }, 

          body: JSON.stringify(job) 

        } 

      ); 

 

      const result = await response.json().catch(() => ({})); 

 

      return json({ 

        jobId: job.jobId, 

        core: "Kick AI Core", 

        accepted: response.ok, 

        javaAcknowledgment: result 

      }, response.ok ? 200 : 502); 

 

    } catch { 

      return json({ 

        jobId: job.jobId, 

        core: "Kick AI Core", 

        accepted: false, 

        error: "Java backend unavailable" 

      }, 503); 

    } 

  } 

}; 

Name = “kick-ai-engine” 

Main = “src/index.ts” 

Compatibility_date = “2026-11-29” 

 

Routes = [ 

  { pattern = “tysav.tech/12*”, zone_name = “tysav.tech” } 

] 

 

[vars] 

CORE_URL = https://tysav.tech 

Name = “kick-ai-core” 

Main = “src/index.ts” 

Compatibility_date = “2026-11-29” 

 

Routes = [ 

  { pattern = “tysav.tech/13*”, zone_name = “tysav.tech” } 

] 

 

[vars] 

JAVA_BACKEND_URL = https://YOUR-JAVA-SDK-HOST 

 

<project xmlns=http://maven.apache.org/POM/4.0.0 

         Xmlns:xsi=http://www.w3.org/2001/XMLSchema-instance 

         Xsi:schemaLocation=http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd> 

  <modelVersion>4.0.0</modelVersion> 

  <groupId>org.tysav</groupId> 

  <artifactId>kick-ai-sdk</artifactId> 

  <version>1.0.0</version> 

 

  <properties> 

    <maven.compiler.release>21</maven.compiler.release> 

    <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding> 

  </properties> 

 

  <dependencies> 

    <dependency> 

      <groupId>com.fasterxml.jackson.core</groupId> 

      <artifactId>jackson-databind</artifactId> 

      <version>2.20.1</version> 

    </dependency> 

  </dependencies> 

</project> 

package org.tysav.kickai; 

 

import com.fasterxml.jackson.databind.JsonNode; 

import com.fasterxml.jackson.databind.ObjectMapper; 

import com.fasterxml.jackson.databind.node.ObjectNode; 

 

import com.sun.net.httpserver.HttpExchange; 

import com.sun.net.httpserver.HttpServer; 

 

import java.io.IOException; 

import java.net.InetSocketAddress; 

import java.nio.charset.StandardCharsets; 

import java.security.MessageDigest; 

import java.util.Map; 

import java.util.concurrent.ConcurrentHashMap; 

 

public final class SdkServer { 

    private static final ObjectMapper JSON = new ObjectMapper(); 

 

    interface MotorAdapter { 

        JsonNode process(JsonNode input) throws Exception; 

    } 

 

    private static final Map<String, MotorAdapter> MOTORS = 

        new ConcurrentHashMap<>(); 

 

    private static String token; 

 

    public static void main(String[] args) throws Exception { 

        token = System.getenv("CORE_TO_JAVA_TOKEN"); 

 

        if (token == null || token.isBlank()) { 

            throw new IllegalStateException( 

                "CORE_TO_JAVA_TOKEN is required" 

            ); 

        } 

 

        HttpServer server = HttpServer.create( 

            new InetSocketAddress("0.0.0.0", 8080), 100 

        ); 

 

        server.createContext("/health", exchange -> { 

            if (!authorized(exchange)) { 

                send(exchange, 401, Map.of("error", "Unauthorized")); 

                return; 

            } 

 

            send(exchange, 200, Map.of( 

                "service", "Kick AI SDK Server", 

                "status", "online" 

            )); 

        }); 

 

        server.createContext("/v1/process", exchange -> { 

            if (!authorized(exchange)) { 

                send(exchange, 401, Map.of("error", "Unauthorized")); 

                return; 

            } 

 

            if (!"POST".equals(exchange.getRequestMethod())) { 

                send(exchange, 405, Map.of("error", "Method not allowed")); 

                return; 

            } 

 

            try { 

                JsonNode request = JSON.readTree( 

                    exchange.getRequestBody() 

                ); 

 

                String jobId = request.path("jobId").asText(""); 

                String motor = request.path("motor").asText(""); 

                JsonNode input = request.get("result"); 

 

                if (jobId.isBlank() || motor.isBlank() || input == null) { 

                    send(exchange, 400, Map.of("error", "Invalid job")); 

                    return; 

                } 

 

                MotorAdapter adapter = MOTORS.get(motor); 

 

                if (adapter == null) { 

                    send(exchange, 501, Map.of( 

                        "error", "Java motor adapter not registered", 

                        "motor", motor 

                    )); 

                    return; 

                } 

 

                JsonNode output = adapter.process(input); 

 

                ObjectNode acknowledgment = JSON.createObjectNode(); 

                acknowledgment.put("jobId", jobId); 

                acknowledgment.put("motor", motor); 

                acknowledgment.put("status", "completed"); 

                acknowledgment.set("result", output); 

 

                send(exchange, 200, acknowledgment); 

 

            } catch (Exception exception) { 

                send(exchange, 500, Map.of( 

                    "error", "Processing failed" 

                )); 

            } 

        }); 

 

        server.setExecutor( 

            java.util.concurrent.Executors.newFixedThreadPool(8) 

        ); 

 

        server.start(); 

        System.out.println("Kick AI SDK listening on port 8080"); 

    } 

 

    private static boolean authorized(HttpExchange exchange) { 

        String supplied = exchange.getRequestHeaders() 

            .getFirst("Authorization"); 

 

        if (supplied == null || !supplied.startsWith("Bearer ")) { 

            return false; 

        } 

 

        byte[] expected = ("Bearer " + token) 

            .getBytes(StandardCharsets.UTF_8); 

        byte[] actual = supplied.getBytes(StandardCharsets.UTF_8); 

 

        return MessageDigest.isEqual(expected, actual); 

    } 

 

    private static void send( 

        HttpExchange exchange, 

        int status, 

        Object body 

    ) throws IOException { 

        byte[] bytes = JSON.writeValueAsBytes(body); 

 

        exchange.getResponseHeaders().set( 

            "Content-Type", "application/json" 

        ); 

 

        exchange.sendResponseHeaders(status, bytes.length); 

        exchange.getResponseBody().write(bytes); 

        exchange.close(); 

    } 

} 

FROM maven:3.9-eclipse-temurin-21 AS build 

WORKDIR /app 

COPY pom.xml . 

COPY src ./src 

RUN mvn -q -DskipTests package 

 

FROM eclipse-temurin:21-jre 

WORKDIR /app 

COPY --from=build /app/target/kick-ai-sdk-1.0.0.jar app.jar 

EXPOSE 8080 

ENTRYPOINT ["java", "-jar", "app.jar"] 

FROM maven:3.9-eclipse-temurin-21 AS build 

WORKDIR /app 

COPY pom.xml . 

COPY src ./src 

RUN mvn -q -DskipTests package 

 

FROM eclipse-temurin:21-jre 

WORKDIR /app 

COPY --from=build /app/target/kick-ai-sdk-1.0.0.jar app.jar 

EXPOSE 8080 

ENTRYPOINT ["java", "-jar", "app.jar"] 

CORE_TO_JAVA_TOKEN=REPLACE_WITH_A_LONG_RANDOM_SECRET 

Name: TYSAV CI 

 

On: 

  Push: 

    Branches: [tysav.tech] 

  Pull_request: 

  Workflow_dispatch: 

 

Permissions: 

  Contents: read 

 

Jobs: 

  Security: 

    Runs-on: ubuntu-latest 

    Steps: 

Uses: actions/checkout@v4 

        With: 

          Fetch-depth: 0 

 

Uses: gitleaks/gitleaks-action@v2 

 

  Workers: 

    Runs-on: ubuntu-latest 

    Strategy: 

      Matrix: 

        Directory: 

          - workers/kick-ai-engine 

          - workers/kick-ai-core 

 

    Steps: 

      - uses: actions/checkout@v4 

      - uses: actions/setup-node@v4 

        With: 

          Node-version: 22 

 

Name: Validate Worker 

        Run: | 

          Npx –yes wrangler@4 deploy \ 

            --dry-run \ 

            --config ${{ matrix.directory }}/wrangler.toml 

 

  Java-sdk: 

    Runs-on: ubuntu-latest 

    Steps: 

      - uses: actions/checkout@v4 

      - uses: actions/setup-java@v4 

        With: 

          Distribution: temurin 

          Java-version: 21 

          Cache: maven 

 

Name: Build SDK 

        Run: mvn -f services/kick-ai-sdk/pom.xml package 

Name: Deploy Kick AI 

 

On: 

  Workflow_dispatch: 

    Inputs: 

      Target: 

        Description: Deployment target 

        Required: true 

        Type: choice 

        Options: 

          - engine 

          - core 

      Confirmation: 

        Description: Type DEPLOY to continue 

        Required: true 

        Type: string 

 

Permissions: 

  Contents: read 

 

Jobs: 

  Deploy: 

    If: inputs.confirmation == ‘DEPLOY’ 

    Runs-on: ubuntu-latest 

    Environment: production 

 

    Steps: 

Uses: actions/checkout@v4 

 

Uses: actions/setup-node@v4 

 

        With: 

          Node-version: 22 

 

Name: Select configuration 

        Id: config 

        Shell: bash 

        Run: | 

          If [ “${{ inputs.target }}” = “engine” ]; then 

            Echo “path=workers/kick-ai-engine/wrangler.toml” >> “$GITHUB_OUTPUT” 

          Else 

            Echo “path=workers/kick-ai-core/wrangler.toml” >> “$GITHUB_OUTPUT” 

          Fi 

 

Name: Verify source 

        Run: | 

          Test -f “${{ steps.config.outputs.path }}” 

          Test -f “$(dirname ‘${{ steps.config.outputs.path }}’)/src/index.ts” 

 

Name: Deploy Worker 

        Env: 

          CLOUDFLARE_API_TOKEN: ${{ secrets.CLOUDFLARE_API_TOKEN }} 

          CLOUDFLARE_ACCOUNT_ID: ${{ secrets.CLOUDFLARE_ACCOUNT_ID }} 

        Run: | 

          Npx –yes wrangler@4 deploy \ 

            --config “${{ steps.config.outputs.path }}” 

# Engine -> Core authentication 

Npx wrangler secret put ENGINE_TO_CORE_TOKEN ` 

  --config workers/kick-ai-engine/wrangler.toml 

 

# Core validates Engine 

Npx wrangler secret put ENGINE_TO_CORE_TOKEN ` 

  --config workers/kick-ai-core/wrangler.toml 

 

# Core -> Java authentication 

Npx wrangler secret put CORE_TO_JAVA_TOKEN ` 

  --config workers/kick-ai-core/wrangler.toml 

CLOUDFLARE_API_TOKEN 

CLOUDFLARE_ACCOUNT_ID 

# Check Engine and its connection to Core 

Invoke-RestMethod ` 

  https://tysav.tech/12/health ` 

  -Method Get 

 

# Submit a test job after registering its motor adapter 

$job = @{ 

    jobId = “kick-test-001” 

    motor = “tensorflow” 

    payload = @{ 

        task = “inference” 

        input = @(1, 2, 3) 

    } 

} | ConvertTo-Json -Depth 10 

 

Invoke-RestMethod ` 

  https://tysav.tech/12/jobs ` 

  -Method Post ` 

  -ContentType “application/json” ` 

  -Body $job 

Maven-jar-plugin 

org.tysav.kickai.SdkServer a 

pom.xml 

workers/kick-ai-engine/src/crypto.ts 

workers/kick-ai-core/src/crypto.ts 

 

export interface EncryptionEnv { 

  PIPELINE_KEYS_JSON: string; 

  ACTIVE_PIPELINE_KEY_ID: string; 

} 

 

Export interface EncryptedEnvelope { 

  Algorithm: “AES-256-GCM”; 

  keyId: string; 

  iv: string; 

  ciphertext: string; 

} 

 

Const encoder = new TextEncoder(); 

Const decoder = new TextDecoder(); 

 

Function toBase64(bytes: Uint8Array): string { 

  Let binary = “”; 

  For (const byte of bytes) { 

    Binary += String.fromCharCode(byte); 

  } 

  Return btoa(binary); 

} 

 

Function fromBase64(value: string): Uint8Array { 

  Const binary = atob(value); 

  Return Uint8Array.from(binary, c => c.charCodeAt(0)); 

} 

 

Function getKeyMaterial(env: EncryptionEnv, keyId: string): Uint8Array { 

  Const keys = JSON.parse(env.PIPELINE_KEYS_JSON) as 

    Record<string, string>; 

 

  Const encoded = keys[keyId]; 

 

  If (!encoded) { 

    Throw new Error(`Encryption key unavailable: ${keyId}`); 

  } 

 

  Const raw = fromBase64(encoded); 

 

  If (raw.length !== 32) { 

    Throw new Error(“AES-256 requires a 32-byte key”); 

  } 

 

  Return raw; 

} 

 

Async function importKey( 

  Env: EncryptionEnv, 

  keyId: string 

): Promise<CryptoKey> { 

  Return crypto.subtle.importKey( 

    “raw”, 

    getKeyMaterial(env, keyId), 

    { name: “AES-GCM” }, 

    False, 

    [“encrypt”, “decrypt”] 

  ); 

} 

 

Function associatedData(jobId: string, motor: string): Uint8Array { 

  Return encoder.encode( 

    `TYSAV-KICK-AI-PIPELINE-V1|${jobId}|${motor}` 

  ); 

} 

 

Export async function encryptJson( 

  Value: unknown, 

  jobId: string, 

  motor: string, 

  env: EncryptionEnv 

): Promise<EncryptedEnvelope> { 

  Const keyId = env.ACTIVE_PIPELINE_KEY_ID; 

 

  If (!keyId) { 

    Throw new Error(“Active encryption key ID is missing”); 

  } 

 

  Const key = await importKey(env, keyId); 

 

  // A fresh 96-bit nonce is generated for every encryption. 

  Const iv = crypto.getRandomValues(new Uint8Array(12)); 

 

  Const plaintext = encoder.encode(JSON.stringify(value)); 

 

  Const encrypted = await crypto.subtle.encrypt( 

    { 

      Name: “AES-GCM”, 

      Iv, 

      additionalData: associatedData(jobId, motor), 

      tagLength: 128 

    }, 

    Key, 

    Plaintext 

  ); 

 

  Return { 

    Algorithm: “AES-256-GCM”, 

    keyId, 

    iv: toBase64(iv), 

    ciphertext: toBase64(new Uint8Array(encrypted)) 

  }; 

} 

 

Export async function decryptJson( 

  Envelope: EncryptedEnvelope, 

  jobId: string, 

  motor: string, 

  env: EncryptionEnv 

): Promise<unknown> { 

  If (envelope.algorithm !== “AES-256-GCM”) { 

    Throw new Error(“Unsupported encryption algorithm”); 

  } 

 

  Const key = await importKey(env, envelope.keyId); 

  Const iv = fromBase64(envelope.iv); 

 

  If (iv.length !== 12) { 

    Throw new Error(“Invalid AES-GCM nonce”); 

  } 

 

  Const ciphertext = fromBase64(envelope.ciphertext); 

 

  Const plaintext = await crypto.subtle.decrypt( 

    { 

      Name: “AES-GCM”, 

      Iv, 

      additionalData: associatedData(jobId, motor), 

      tagLength: 128 

    }, 

    Key, 

    Ciphertext 

  ); 

 

  Return JSON.parse(decoder.decode(plaintext)); 

} 

import { encryptJson } from "./crypto"; 

PIPELINE_KEYS_JSON: string; 

ACTIVE_PIPELINE_KEY_ID: string; 

PIPELINE_KEYS_JSON: string; 

ACTIVE_PIPELINE_KEY_ID: string; 

Import { decryptJson, EncryptedEnvelope } from “./crypto”; 

PIPELINE_KEYS_JSON: string; 

Let job: { 

  jobId: string; 

  motor: string; 

  encryptedResult: EncryptedEnvelope; 

}; 

If ( 

  !job.jobId || 

  !job.motor || 

  !job.encryptedResult 

) { 

  Return json({ error: “Invalid encrypted job” }, 400); 

} 

 

Try { 

  Const decryptedResult = await decryptJson( 

    Job.encryptedResult, 

    Job.jobId, 

    Job.motor, 

    Env 

  ); 

 

  Const response = await fetch( 

    `${env.JAVA_BACKEND_URL}/v1/process`, 

    { 

      Method: “POST”, 

      Headers: { 

        “Content-Type”: “application/json”, 

        Authorization: `Bearer ${env.CORE_TO_JAVA_TOKEN}` 

      }, 

      Body: JSON.stringify({ 

        jobId: job.jobId, 

        motor: job.motor, 

        result: decryptedResult 

      }) 

    } 

  ); 

 

  Const result = await response.json().catch(() => ({})); 

 

  Return json({ 

    jobId: job.jobId, 

    core: “Kick AI Core”, 

    encryption: “AES-256-GCM”, 

    accepted: response.ok, 

    javaAcknowledgment: result 

  }, response.ok ? 200 : 502); 

 

} catch { 

  Return json({ 

    jobId: job.jobId, 

    accepted: false, 

    error: “Encrypted payload validation or processing failed” 

  }, 400); 

} 

$key = [Convert]::ToBase64String( 

    [System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32) 

) 

 

$keys = @{ 

    “tysav-k1” = $key 

} | ConvertTo-Json -Compress 

 

Write-Host “Key ID: tysav-k1” 

Write-Host “Save this key securely:” 

Write-Host $keys 

Npx wrangler secret put PIPELINE_KEYS_JSON ` 

  --config workers/kick-ai-engine/wrangler.toml 

 

Npx wrangler secret put PIPELINE_KEYS_JSON ` 

  --config workers/kick-ai-core/wrangler.toml 

Npx wrangler secret put ACTIVE_PIPELINE_KEY_ID ` 

  --config workers/kick-ai-engine/wrangler.toml 

tysav-k1 

PIPELINE_KEYS_JSON 

 

Interface Env { 

  ENCRYPTION_MASTER_KEY: string; 

  CRYPTO_API_TOKEN: string; 

  CORE_URL?: string; 

  CORE_TOKEN?: string; 

} 

 

Const encoder = new TextEncoder(); 

Const decoder = new TextDecoder(); 

 

Const VERSION = 1; 

Const MAX_BODY = 1024 * 1024; 

 

Function toBase64(data: Uint8Array): string { 

  Let binary = “”; 

  For (const byte of data) binary += String.fromCharCode(byte); 

  Return btoa(binary); 

} 

 

Function fromBase64(value: string): Uint8Array { 

  Const binary = atob(value); 

  Return Uint8Array.from(binary, c => c.charCodeAt(0)); 

} 

 

Function toHex(data: ArrayBuffer): string { 

  Return Array.from(new Uint8Array(data)) 

    .map(b => b.toString(16).padStart(2, “0”)) 

    .join(“”); 

} 

 

Function dateKey(date = new Date()): string { 

  Return date.toISOString().slice(0, 10); 

} 

 

Async function deriveDailyKey(env: Env, day: string) { 

  Const master = await crypto.subtle.importKey( 

    “raw”, 

    fromBase64(env.ENCRYPTION_MASTER_KEY), 

    “HKDF”, 

    False, 

    [“deriveKey”] 

  ); 

 

  Return crypto.subtle.deriveKey( 

    { 

      Name: “HKDF”, 

      Hash: “SHA-256”, 

      Salt: encoder.encode(“TYSAV-CRYPTO-V1”), 

      Info: encoder.encode(`TYSAV-AES-256-GCM:${day}`) 

    }, 

    Master, 

    { name: “AES-GCM”, length: 256 }, 

    False, 

    [“encrypt”, “decrypt”] 

  ); 

} 

 

Async function hashData(text: string, algorithm: string) { 

  Const digest = await crypto.subtle.digest( 

    Algorithm, 

    Encoder.encode(text) 

  ); 

  Return toHex(digest); 

} 

 

Async function encryptData(text: string, env: Env) { 

  Const day = dateKey(); 

  Const key = await deriveDailyKey(env, day); 

 

  Const iv = crypto.getRandomValues(new Uint8Array(12)); 

  Const aad = encoder.encode(`TYSAV:${VERSION}:${day}`); 

 

  Const ciphertext = await crypto.subtle.encrypt( 

    { name: “AES-GCM”, iv, additionalData: aad }, 

    Key, 

    Encoder.encode(text) 

  ); 

 

  Return { 

    Version: VERSION, 

    Algorithm: “AES-256-GCM”, 

    keyId: day, 

    iv: toBase64(iv), 

    ciphertext: toBase64(new Uint8Array(ciphertext)) 

  }; 

} 

 

Async function decryptData(payload: any, env: Env) { 

  If ( 

    Payload?.version !== VERSION || 

    Payload?.algorithm !== “AES-256-GCM” || 

    Typeof payload.keyId !== “string” || 

    !/^\d{4}-\d{2}-\d{2}$/.test(payload.keyId) || 

    Typeof payload.iv !== “string” || 

    Typeof payload.ciphertext !== “string” 

  ) { 

    Throw new Error(“Invalid encrypted payload”); 

  } 

 

  Const day = payload.keyId; 

  Const key = await deriveDailyKey(env, day); 

 

  Const plaintext = await crypto.subtle.decrypt( 

    { 

      Name: “AES-GCM”, 

      Iv: fromBase64(payload.iv), 

      additionalData: encoder.encode(`TYSAV:${VERSION}:${day}`) 

    }, 

    Key, 

    fromBase64(payload.ciphertext) 

  ); 

 

  Return decoder.decode(plaintext); 

} 

 

Function json(data: unknown, status = 200) { 

  Return Response.json(data, { 

    Status, 

    Headers: { 

      “Cache-Control”: “no-store”, 

      “X-Content-Type-Options”: “nosniff” 

    } 

  }); 

} 

 

Export default { 

  Async fetch(request: Request, env: Env): Promise<Response> { 

    Const url = new URL(request.url); 

 

    If (request.method === “GET” && url.pathname === “/crypto/health”) { 

      Return json({ 

        Service: “TYSAV Hashing Encryption Engine”, 

        Status: “online”, 

        Algorithms: [“SHA-256”, “SHA-512”, “AES-256-GCM”], 

        Rotation: “daily UTC”, 

        keyId: dateKey() 

      }); 

    } 

 

    If ( 

      Request.headers.get(“Authorization”) !== 

      `Bearer ${env.CRYPTO_API_TOKEN}` 

    ) { 

      Return json({ error: “Unauthorized” }, 401); 

    } 

 

    If (request.method !== “POST”) { 

      Return json({ error: “Method not allowed” }, 405); 

    } 

 

    Const length = Number(request.headers.get(“Content-Length”) || 0); 

    If (length > MAX_BODY) { 

      Return json({ error: “Request too large” }, 413); 

    } 

 

    Try { 

      Const body = await request.json() as any; 

 

      If (url.pathname === “/crypto/hash”) { 

        If (typeof body.text !== “string”) { 

          Return json({ error: “text required” }, 400); 

        } 

 

        Const algorithm = body.algorithm || “SHA-256”; 

        If (![“SHA-256”, “SHA-512”].includes(algorithm)) { 

          Return json({ error: “Unsupported hash algorithm” }, 400); 

        } 

 

        Return json({ 

          Algorithm, 

          Hash: await hashData(body.text, algorithm) 

        }); 

      } 

 

      If (url.pathname === “/crypto/encrypt”) { 

        If (typeof body.text !== “string”) { 

          Return json({ error: “text required” }, 400); 

        } 

 

        Return json({ 

          Encrypted: await encryptData(body.text, env) 

        }); 

      } 

 

      If (url.pathname === “/crypto/decrypt”) { 

        Return json({ 

          Plaintext: await decryptData(body.encrypted, env) 

        }); 

      } 

 

      Return json({ error: “Unknown crypto endpoint” }, 404); 

 

    } catch { 

      Return json({ error: “Invalid request or cryptographic operation failed” }, 400); 

    } 

  } 

}; 

ENCRYPTION_MASTER_KEY Random 32-byte master key, Base64 encoded 

CRYPTO_API_TOKEN API authentication token 

CORE_TOKEN Optional Kick AI Core authentication 

$bytes = New-Object byte[] 32 

$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create() 

$rng.GetBytes($bytes) 

 

$key = [Convert]::ToBase64String($bytes) 

$key | Set-Clipboard 

Write-Host "Master key copied to clipboard" 

 

$token = [Convert]::ToBase64String( 

    [System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32) 

) 

 

Write-Host "API token: $token" 

Npx wrangler secret put ENCRYPTION_MASTER_KEY 

Npx wrangler secret put CRYPTO_API_TOKEN 

Npx wrangler secret put CORE_TOKEN 

GET /crypto/health Engine health 

POST /crypto/hash SHA-256 / SHA-512 

POST /crypto/encrypt AES-256-GCM 

POST /crypto/decrypt Decryption 

$headers = @{ 

  Authorization = “Bearer YOUR_API_TOKEN” 

  “Content-Type” = “application/json” 

} 

 

$body = @{ 

  Text = “TYSAV Database protected data” 

} | ConvertTo-Json 

 

Invoke-RestMethod ` 

  -Uri https://tysav.tech/crypto/encrypt ` 

  -Method POST ` 

  -Headers $headers ` 

  -Body $body 

Name = “kick-ai” 

Main = “src/index.ts” 

Compatibility_date = “2026-11-29” 

 

Routes = [ 

  { pattern = “tysav.tech/crypto/*”, zone_name = “tysav.tech” } 

] 

Name = “tysav-ai” 

Main = “src/index.ts” 

Compatibility_date = “2026-11-29” 

 

Routes = [ 

  { pattern = “tysav.tech/crypto/*”, zone_name = “tysav.tech” } 

] 

Content-Length 

From pathlib import Path 

Import zipfile 

 

Root = Path(“/mnt/data/tysav-cloudflare-crypto-engine”) 

P = root / “tests” / “crypto-engine.test.mjs” 

S = p.read_text() 

Old = ‘’’test(“daily key derivation is stable for a date and different across dates”, async () => { 

  Const a = await deriveDailyKey(env, “2026-11-29”); 

  Const b = await deriveDailyKey(env, “2026-11-29”); 

  Const c = await deriveDailyKey(env, “2026-11-30”); 

  Const rawA = new Uint8Array(await webcrypto.subtle.exportKey(“raw”, a)); 

  Const rawB = new Uint8Array(await webcrypto.subtle.exportKey(“raw”, b)); 

  Const rawC = new Uint8Array(await webcrypto.subtle.exportKey(“raw”, c)); 

  Assert.deepEqual(rawA, rawB); 

  Assert.notDeepEqual(rawA, rawC); 

});’’’ 

New = ‘’’test(“daily key derivation is stable for a date and different across dates”, async () => { 

  Const a = await deriveDailyKey(env, “2026-11-29”); 

  Const b = await deriveDailyKey(env, “2026-11-29”); 

  Const c = await deriveDailyKey(env, “2026-11-30”); 

  Const iv = new Uint8Array(12); 

  Const data = new TextEncoder().encode(“same test input”); 

  Const encryptWith = (key) => webcrypto.subtle.encrypt( 

    { name: “AES-GCM”, iv }, 

    Key, 

    Data, 

  ); 

  Const [cipherA, cipherB, cipherC] = await Promise.all([ 

    encryptWith(a), encryptWith(b), encryptWith(c), 

  ]); 

  Assert.deepEqual(new Uint8Array(cipherA), new Uint8Array(cipherB)); 

  Assert.notDeepEqual(new Uint8Array(cipherA), new Uint8Array(cipherC)); 

});’’’ 

Assert old in s 

p.write_text(s.replace(old, new), encoding=”utf-8”) 

zip_path = Path(“/mnt/data/tysav-cloudflare-crypto-engine.zip”) 

with zipfile.ZipFile(zip_path, “w”, zipfile.ZIP_DEFLATED) as z: 

    for f in root.rglob(“*”): 

        if f.is_file("C:\Users\Owner\OneDrive\tysav.tech\Index.html\Kick AI.exe\KickAI_TensorFlow_Board"): 

            z.write(f, f.relative_to(root.parent)) 

print(“Updated test and rebuilt archive.”) 

</script> 

 