// Draw the shared canvas directly. No pixel readback or friend data in the main domain.
function installRank(sdk, api, screen) {
  let context, renderer, dirty
  sdk.hasRank = () => typeof api.getOpenDataContext === 'function'
  sdk.rankMessage = json => {
    try {
      const m = JSON.parse(json)
      context = context || api.getOpenDataContext()
      if (m.action === 'load') {
        context.canvas.width = m.width
        context.canvas.height = m.height
      }
      dirty=true
      context.postMessage(m)
      return true
    } catch (_) { return false }
  }
  sdk.drawRank = (x,y,w,h,vw,vh) => {
    try {
      if (!renderer) renderer = rankRenderer(screen().getContext('webgl2'))
      renderer(context.canvas,x,y,w,h,vw,vh,dirty)
      dirty=false
      return true
    } catch (_) { renderer=null; return false }
  }
}

function rankRenderer(gl) {
  const program=gl.createProgram()
  for (const [type,source] of [
    [gl.VERTEX_SHADER,`#version 300 es
      out vec2 uv;
      void main(){
        vec2 p=vec2(gl_VertexID & 1, gl_VertexID >> 1);
        uv=vec2(p.x,1.0-p.y);
        gl_Position=vec4(p*2.0-1.0,0.0,1.0);
      }`],
    [gl.FRAGMENT_SHADER,`#version 300 es
      precision mediump float;
      uniform sampler2D board;
      in vec2 uv;
      out vec4 color;
      void main(){color=texture(board,uv);}`]
  ]) {
    const shader=gl.createShader(type)
    gl.shaderSource(shader,source)
    gl.compileShader(shader)
    gl.attachShader(program,shader)
    gl.deleteShader(shader)
  }
  gl.linkProgram(program)
  if (!gl.getProgramParameter(program,gl.LINK_STATUS)) throw Error('rank shader')
  const texture=gl.createTexture(), vao=gl.createVertexArray()
  let updated=0, lastWidth=0
  return (canvas,x,y,w,h,vw,vh,dirty) => {
    const W=gl.drawingBufferWidth,H=gl.drawingBufferHeight,s=Math.min(W/vw,H/vh)
    const get=k=>gl.getParameter(k)
    const viewport=get(gl.VIEWPORT), mask=get(gl.COLOR_WRITEMASK)
    const fb=get(gl.DRAW_FRAMEBUFFER_BINDING), v=get(gl.VERTEX_ARRAY_BINDING)
    const old=get(gl.CURRENT_PROGRAM), unit=get(gl.ACTIVE_TEXTURE)
    const flags=[gl.SCISSOR_TEST,gl.DEPTH_TEST,gl.STENCIL_TEST,gl.CULL_FACE,gl.BLEND].filter(k=>gl.isEnabled(k))
    gl.activeTexture(gl.TEXTURE0)
    const tex=get(gl.TEXTURE_BINDING_2D), sampler=get(gl.SAMPLER_BINDING)
    try {
      gl.bindSampler(0,null)
      gl.bindTexture(gl.TEXTURE_2D,texture)
      if (dirty || Date.now()-updated>=160 || lastWidth!==canvas.width) {
        const unpack=[gl.UNPACK_FLIP_Y_WEBGL,gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,gl.UNPACK_ROW_LENGTH,gl.UNPACK_SKIP_PIXELS,gl.UNPACK_SKIP_ROWS]
        const prior=unpack.map(get), buffer=get(gl.PIXEL_UNPACK_BUFFER_BINDING)
        try {
          gl.bindBuffer(gl.PIXEL_UNPACK_BUFFER,null)
          unpack.forEach(k=>gl.pixelStorei(k,0))
          gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR)
          gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,canvas)
          updated=Date.now()
          lastWidth=canvas.width
        } finally {
          unpack.forEach((k,i)=>gl.pixelStorei(k,prior[i]))
          gl.bindBuffer(gl.PIXEL_UNPACK_BUFFER,buffer)
        }
      }
      flags.forEach(k=>gl.disable(k))
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER,null)
      gl.colorMask(true,true,true,true)
      gl.viewport((W-vw*s)/2+x*s,(H-vh*s)/2+(vh-y-h)*s,w*s,h*s)
      gl.useProgram(program)
      gl.bindVertexArray(vao)
      gl.drawArrays(gl.TRIANGLE_STRIP,0,4)
    } finally {
      gl.bindVertexArray(v)
      gl.useProgram(old)
      gl.viewport(...viewport)
      gl.colorMask(...mask)
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER,fb)
      flags.forEach(k=>gl.enable(k))
      gl.bindTexture(gl.TEXTURE_2D,tex)
      gl.bindSampler(0,sampler)
      gl.activeTexture(unit)
    }
  }
}
