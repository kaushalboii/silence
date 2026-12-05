// ============================================================================
// WebGL2 Pixel-Art Surfel Splat Engine (3px/4px grid, Bayer dither, outlines)
// ============================================================================
function createSplatRenderer(canvas) {
  const gl = canvas.getContext('webgl2', { antialias: false, alpha: false, preserveDrawingBuffer: true, powerPreference: 'high-performance' });
  if (!gl) throw new Error('WebGL2 is required.');

  const compile = (type, src) => {
    const sh = gl.createShader(type);
    gl.shaderSource(sh, src);
    gl.compileShader(sh);
    if (!gl.getShaderParameter(sh, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(sh));
    return sh;
  };
  const link = (vs, fs) => {
    const p = gl.createProgram();
    gl.attachShader(p, compile(gl.VERTEX_SHADER, vs));
    gl.attachShader(p, compile(gl.FRAGMENT_SHADER, fs));
    gl.linkProgram(p);
    if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(p));
    return p;
  };

  const pSplat = link(/*glsl*/`#version 300 es
    precision highp float;
    layout(location=0) in vec2 aQuad;
    layout(location=1) in vec4 aPosRad; // xyz, radius
    layout(location=2) in vec4 aNrmLit; // nx, ny, nz, emissive
    layout(location=3) in vec3 aCol;

    uniform mat4 uVP;
    uniform vec3 uCamRight, uCamUp, uCamPos;
    uniform vec3 uSunDir, uSunCol, uAmbCol;
    uniform vec4 uFire; // xyz, intensity

    out vec2 vUv;
    out vec3 vCol;

    void main() {
      vec3 pos = aPosRad.xyz;
      float r = aPosRad.w;
      vec3 n = aNrmLit.xyz;
      float nl = length(n);
      vec3 T, B, N;
      if (nl < 0.1) {
        // Billboard splat (foliage, fire, smoke, surf spray)
        T = uCamRight;
        B = uCamUp;
        N = normalize(uCamPos - pos);
      } else {
        N = n / nl;
        vec3 upRef = abs(N.y) < 0.92 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
        T = normalize(cross(upRef, N));
        B = cross(N, T);
      }
      vec3 wp = pos + (T * aQuad.x + B * aQuad.y) * r;
      gl_Position = uVP * vec4(wp, 1.0);
      vUv = aQuad;

      float ndl = max(dot(N, uSunDir), 0.0);
      vec3 lit = aCol * (uAmbCol + uSunCol * (0.25 + 0.85 * ndl));

      // Warm flickering campfire / torch splat light
      if (uFire.w > 0.01) {
        vec3 fv = uFire.xyz - pos;
        float fd2 = dot(fv, fv);
        float att = uFire.w / (1.0 + 0.14 * fd2);
        float fdiff = nl < 0.1 ? 0.8 : max(dot(N, normalize(fv)), 0.15);
        lit += aCol * vec3(1.15, 0.56, 0.20) * att * fdiff;
      }

      // Emissive override (fire, sun lantern, beacon glow)
      vCol = mix(lit, aCol * 1.45, clamp(aNrmLit.w, 0.0, 1.0));
    }
  `, /*glsl*/`#version 300 es
    precision highp float;
    in vec2 vUv;
    in vec3 vCol;
    out vec4 oCol;
    void main() {
      if (dot(vUv, vUv) > 1.0) discard;
      oCol = vec4(vCol, 1.0);
    }
  `);

  const pPost = link(/*glsl*/`#version 300 es
    precision highp float;
    out vec2 vUv;
    void main() {
      vec2 p = vec2(float((gl_VertexID & 1) * 4 - 1), float((gl_VertexID >> 1) * 4 - 1));
      gl_Position = vec4(p, 0.0, 1.0);
      vUv = p * 0.5 + 0.5;
    }
  `, /*glsl*/`#version 300 es
    precision highp float;
    in vec2 vUv;
    uniform sampler2D uColor, uDepth;
    uniform vec2 uTexSize;
    uniform vec3 uSkyTop, uSkyHor, uSunDir, uSunCol;
    uniform float uTime, uIsNight;
    out vec4 oCol;

    float bayer4(vec2 p) {
      int x = int(mod(p.x, 4.0));
      int y = int(mod(p.y, 4.0));
      int idx = y * 4 + x;
      float m[16] = float[16](
        0.0, 8.0, 2.0,10.0,
       12.0, 4.0,14.0, 6.0,
        3.0,11.0, 1.0, 9.0,
       15.0, 7.0,13.0, 5.0
      );
      return (m[idx] + 0.5) / 16.0 - 0.5;
    }

    float hash21(vec2 p) {
      p = fract(p * vec2(123.34, 456.21));
      p += dot(p, p + 45.32);
      return fract(p.x * p.y);
    }

    void main() {
      vec2 px = floor(vUv * uTexSize);
      vec2 uv = (px + 0.5) / uTexSize;
      float d = texture(uDepth, uv).r;
      float b = bayer4(px);
      vec3 col;

      if (d > 0.9999) {
        // 24h Pixel-Art Sky + Sun/Moon Disc + Stars
        float hy = clamp(uv.y * 1.15 - 0.1, 0.0, 1.0);
        col = mix(uSkyHor, uSkyTop, clamp(hy + b * 0.10, 0.0, 1.0));
        vec2 sunScreen = vec2(0.5 + uSunDir.x * 0.36, 0.25 + uSunDir.y * 0.58);
        float sd = length((uv - sunScreen) * vec2(uTexSize.x / uTexSize.y, 1.0));
        if (sd < 0.065) col = mix(uSunCol * 1.2, vec3(1.0, 0.98, 0.88), step(sd, 0.042));
        if (uIsNight > 0.5 && hy > 0.22) {
          float st = hash21(floor(px * 0.5));
          if (st > 0.992) col += vec3(0.75, 0.85, 1.0) * (0.6 + 0.4 * sin(uTime * 3.0 + st * 40.0));
        }
      } else {
        col = texture(uColor, uv).rgb;
        // Depth-edge silhouette outline for crisp pixel-art diorama readability
        vec2 t = 1.0 / uTexSize;
        float dL = texture(uDepth, uv - vec2(t.x, 0.0)).r;
        float dR = texture(uDepth, uv + vec2(t.x, 0.0)).r;
        float dU = texture(uDepth, uv + vec2(0.0, t.y)).r;
        float dD = texture(uDepth, uv - vec2(0.0, t.y)).r;
        float edge = max(max(dL - d, dR - d), max(dU - d, dD - d));
        if (edge > 0.0055) col *= 0.28;

        // Atmospheric horizon fog into sky color (distant ocean edge only)
        float fog = smoothstep(0.978, 0.9985, d);
        col = mix(col, uSkyHor * 0.9, fog);
      }

      // Palette-snap quantization + Bayer ordered dithering (pixelart-gaussiansplat style)
      float levels = 11.0;
      col = floor(clamp(col, 0.0, 1.0) * levels + b * 0.85 + 0.5) / levels;
      oCol = vec4(col, 1.0);
    }
  `);

  // Quad & Dynamic Instance Buffer (MAX 18,000 surfels, 11 floats = 44 bytes/inst)
  const MAX_SPLATS = 18000;
  const vaoSplat = gl.createVertexArray();
  gl.bindVertexArray(vaoSplat);

  const qb = gl.createBuffer();
  gl.bindBuffer(gl.ARRAY_BUFFER, qb);
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
  gl.enableVertexAttribArray(0);
  gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);

  const ib = gl.createBuffer();
  gl.bindBuffer(gl.ARRAY_BUFFER, ib);
  gl.bufferData(gl.ARRAY_BUFFER, MAX_SPLATS * 44, gl.DYNAMIC_DRAW);
  const setupInst = (loc, sz, off) => {
    gl.enableVertexAttribArray(loc);
    gl.vertexAttribPointer(loc, sz, gl.FLOAT, false, 44, off);
    gl.vertexAttribDivisor(loc, 1);
  };
  setupInst(1, 4, 0);  // aPosRad
  setupInst(2, 4, 16); // aNrmLit
  setupInst(3, 3, 32); // aCol

  const vaoPost = gl.createVertexArray();

  // Low-res Pixel Art Offscreen Render Target
  let rw = 320, rh = 180, pxScale = 3;
  let fbo, cTex, dTex;
  const mkTex = (intFmt, fmt, type) => {
    const t = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, t);
    gl.texImage2D(gl.TEXTURE_2D, 0, intFmt, rw, rh, 0, fmt, type, null);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    return t;
  };
  const resize = () => {
    const w = max(320, innerWidth), h = max(180, innerHeight);
    canvas.width = w; canvas.height = h;
    rw = max(180, floor(w / pxScale));
    rh = max(100, floor(h / pxScale));
    if (fbo) { gl.deleteFramebuffer(fbo); gl.deleteTexture(cTex); gl.deleteTexture(dTex); }
    fbo = gl.createFramebuffer();
    gl.bindFramebuffer(gl.FRAMEBUFFER, fbo);
    cTex = mkTex(gl.RGBA8, gl.RGBA, gl.UNSIGNED_BYTE);
    dTex = mkTex(gl.DEPTH_COMPONENT24, gl.DEPTH_COMPONENT, gl.UNSIGNED_INT);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, cTex, 0);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.TEXTURE_2D, dTex, 0);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  };
  resize();

  const uS = (n) => gl.getUniformLocation(pSplat, n);
  const uP = (n) => gl.getUniformLocation(pPost, n);
  const locS = { vp: uS('uVP'), cr: uS('uCamRight'), cu: uS('uCamUp'), cp: uS('uCamPos'), sd: uS('uSunDir'), sc: uS('uSunCol'), ac: uS('uAmbCol'), fi: uS('uFire') };
  const locP = { col: uP('uColor'), dep: uP('uDepth'), ts: uP('uTexSize'), st: uP('uSkyTop'), sh: uP('uSkyHor'), sd: uP('uSunDir'), sc: uP('uSunCol'), tm: uP('uTime'), ni: uP('uIsNight') };

  return {
    get pxScale() { return pxScale; },
    setPxScale(s) { pxScale = s; resize(); },
    resize,
    render(splatData, nSplats, cam, eye, env, fire, time) {
      const count = min(nSplats, MAX_SPLATS);
      gl.bindFramebuffer(gl.FRAMEBUFFER, fbo);
      gl.viewport(0, 0, rw, rh);
      gl.enable(gl.DEPTH_TEST);
      gl.depthFunc(gl.LESS);
      gl.clearColor(0, 0, 0, 1);
      gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);

      gl.useProgram(pSplat);
      gl.bindVertexArray(vaoSplat);
      gl.bindBuffer(gl.ARRAY_BUFFER, ib);
      gl.bufferSubData(gl.ARRAY_BUFFER, 0, splatData.subarray(0, count * 11));
      gl.uniformMatrix4fv(locS.vp, false, cam.vp);
      gl.uniform3fv(locS.cr, cam.right);
      gl.uniform3fv(locS.cu, cam.up);
      gl.uniform3fv(locS.cp, eye);
      gl.uniform3fv(locS.sd, env.sunDir);
      gl.uniform3fv(locS.sc, env.sunCol);
      gl.uniform3fv(locS.ac, env.ambCol);
      gl.uniform4fv(locS.fi, fire);
      gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, count);

      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.viewport(0, 0, canvas.width, canvas.height);
      gl.disable(gl.DEPTH_TEST);
      gl.useProgram(pPost);
      gl.bindVertexArray(vaoPost);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, cTex); gl.uniform1i(locP.col, 0);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, dTex); gl.uniform1i(locP.dep, 1);
      gl.uniform2f(locP.ts, rw, rh);
      gl.uniform3fv(locP.st, env.skyT);
      gl.uniform3fv(locP.sh, env.skyH);
      gl.uniform3fv(locP.sd, env.sunDir);
      gl.uniform3fv(locP.sc, env.sunCol);
      gl.uniform1f(locP.tm, time);
      gl.uniform1f(locP.ni, env.isNight ? 1.0 : 0.0);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
    },
  };
}
