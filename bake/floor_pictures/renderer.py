from __future__ import annotations

import ctypes as C
import os
import re

import numpy as np

DEVICE = 0x313F
DEVICES_MOST = 16
EXTENSIONS = 0x3055
SOFTWARE = b"EGL_MESA_device_software"
CONTEXT_ATTRIBUTES = (0x3098, 4, 0x30FB, 5, 0x3038)
GL_RENDERER = 0x1F01
GL_RELEASE = 0x1F02

CALLS = """CreateShader:I:I ShaderSource::IiPP CompileShader::I GetShaderiv::IIP GetShaderInfoLog::IiPP CreateProgram:I: AttachShader::II
LinkProgram::I GetProgramiv::IIP GetProgramInfoLog::IiPP UseProgram::I GetActiveUniform::IIiPPPP GetUniformLocation:i:IP DrawArrays::Iii
Viewport::iiii CreateTextures::IiP TextureStorage2D::IiIii TextureSubImage2D::IiiiiiIIP TextureParameteri::IIi GenerateTextureMipmap::I
BindTextureUnit::II CreateFramebuffers::iP NamedFramebufferTexture::IIIi NamedFramebufferDrawBuffers::IiP BindFramebuffer::II
CreateVertexArrays::iP BindVertexArray::I GetTextureImage::IiIIiP DeleteTextures::iP DeleteProgram::I DeleteShader::I Uniform1i::ii Uniform1f::if
Uniform2fv::iiP Uniform3fv::iiP Uniform4fv::iiP Uniform1fv::iiP Uniform1iv::iiP Uniform2iv::iiP Uniform3iv::iiP Uniform4iv::iiP GetError:I:
GetString:s:I Clear::I DeleteFramebuffers::iP"""
TYPES = {"I": C.c_uint, "i": C.c_int, "f": C.c_float, "P": C.c_void_p, "s": C.c_char_p, "": None}
SAMPLER_2D = 0x8B5E
FLOAT_TYPES = {0x1406: 1, 0x8B50: 2, 0x8B51: 3, 0x8B52: 4}
INT_TYPES = {0x1404: 1, 0x8B56: 1, 0x8B53: 2, 0x8B54: 3, 0x8B55: 4}


class NoSoftwareRenderer(RuntimeError):
    pass


def failure(why):
    return NoSoftwareRenderer(
        "floor pictures (8u) need Mesa's software renderer (llvmpipe) through EGL, and %s; "
        "install Mesa with its llvmpipe driver and libepoxy, and run the step without a graphics chip" % why)


class Renderer:
    def __init__(self):
        os.environ["MESA_SHADER_CACHE_DISABLE"] = "true"
        os.environ.pop("__EGL_VENDOR_LIBRARY_FILENAMES", None)
        os.environ.pop("LIBGL_ALWAYS_SOFTWARE", None)
        os.environ["GALLIUM_DRIVER"] = "llvmpipe"
        try:
            self.epoxy = C.CDLL("libepoxy.so.0")
        except OSError as error:
            raise failure("libepoxy is missing") from error
        for entry in CALLS.split():
            name, result, args = entry.split(":")
            setattr(self, name, self.function("gl" + name, result, args))
        try:
            handle = self.function("eglGetPlatformDisplayEXT", "P", "IPP")(DEVICE, self.software_device(), None)
            if not handle or not self.function("eglInitialize", "I", "PPP")(handle, None, None):
                raise failure("EGL could not start a software display")
            self.function("eglBindAPI", "I", "I")(0x30A2)
            attributes = (C.c_int * len(CONTEXT_ATTRIBUTES))(*CONTEXT_ATTRIBUTES)
            context = self.function("eglCreateContext", "P", "PPPP")(handle, None, None, C.addressof(attributes))
            if not context or not self.function("eglMakeCurrent", "I", "PPPP")(handle, None, None, context):
                raise failure("EGL could not make a context")
        except AttributeError as error:
            raise failure("EGL is missing") from error
        self.renderer = self.GetString(GL_RENDERER).decode()
        self.version = self.GetString(GL_RELEASE).decode()
        if "llvmpipe" not in self.renderer.lower():
            raise failure("the renderer is %r" % self.renderer)
        match = re.search(r"Mesa (\d+\.\d+\.\d+)", self.version)
        if match is None:
            raise failure("the version %r is not Mesa's" % self.version)
        self.mesa = match.group(1)
        array = C.c_uint()
        self.CreateVertexArrays(1, C.addressof(array))
        self.BindVertexArray(array.value)
        self.targets = {}

    def software_device(self):
        """The EGL device that is Mesa's software renderer, whatever graphics chips and drivers the machine has."""
        devices, count = (C.c_void_p * DEVICES_MOST)(), C.c_int()
        self.function("eglQueryDevicesEXT", "I", "iPP")(DEVICES_MOST, C.addressof(devices), C.addressof(count))
        said = self.function("eglQueryDeviceStringEXT", "s", "Pi")
        for device in devices[:count.value]:
            if SOFTWARE in (said(device, EXTENSIONS) or b"").split():
                return device
        raise failure("EGL names no software device")

    def function(self, name, result, args):
        pointer = C.c_void_p.in_dll(self.epoxy, "epoxy_" + name)
        return C.cast(pointer, C.CFUNCTYPE(TYPES[result], *[TYPES[a] for a in args]))

    def texture(self, data):
        data = np.ascontiguousarray(data)
        height, width = data.shape[:2]
        handle = C.c_uint()
        self.CreateTextures(0x0DE1, 1, C.addressof(handle))
        levels = int(np.log2(max(width, height))) + 1
        self.TextureStorage2D(handle.value, levels, 0x8058, width, height)
        self.TextureSubImage2D(handle.value, 0, 0, 0, width, height, 0x1908, 0x1401, data.ctypes.data)
        self.GenerateTextureMipmap(handle.value)
        self.TextureParameteri(handle.value, 0x2801, 0x2703)
        self.TextureParameteri(handle.value, 0x2800, 0x2601)
        for wrap in (0x2802, 0x2803):
            self.TextureParameteri(handle.value, wrap, 0x2901)
        return handle.value

    def shader(self, kind, source, name):
        handle = self.CreateShader(kind)
        text = C.c_char_p(source.encode())
        self.ShaderSource(handle, 1, C.addressof(text), None)
        self.CompileShader(handle)
        ok = C.c_int()
        self.GetShaderiv(handle, 0x8B81, C.addressof(ok))
        if not ok.value:
            log = C.create_string_buffer(4000)
            self.GetShaderInfoLog(handle, 4000, None, C.addressof(log))
            raise RuntimeError("floor pictures: %s does not compile: %s" % (name, log.value.decode()))
        return handle

    def program(self, vertex, fragment, name):
        handle = self.CreateProgram()
        shaders = (self.shader(0x8B31, vertex, name + ".vert"), self.shader(0x8B30, fragment, name + ".frag"))
        for shader in shaders:
            self.AttachShader(handle, shader)
        self.LinkProgram(handle)
        ok = C.c_int()
        self.GetProgramiv(handle, 0x8B82, C.addressof(ok))
        if not ok.value:
            log = C.create_string_buffer(4000)
            self.GetProgramInfoLog(handle, 4000, None, C.addressof(log))
            raise RuntimeError("floor pictures: %s does not link: %s" % (name, log.value.decode()))
        count = C.c_int()
        self.GetProgramiv(handle, 0x8B86, C.addressof(count))
        uniforms = {}
        for index in range(count.value):
            text = C.create_string_buffer(200)
            size, kind = C.c_int(), C.c_uint()
            self.GetActiveUniform(handle, index, 200, None, C.addressof(size), C.addressof(kind), C.addressof(text))
            uniforms[re.sub(r"\[0\]$", "", text.value.decode())] = (self.GetUniformLocation(handle, C.addressof(text)), size.value, kind.value)
        return {"id": handle, "uniforms": uniforms, "units": {}}

    def set(self, program, values):
        self.UseProgram(program["id"])
        for name, value in values.items():
            if name not in program["uniforms"]:
                continue
            location, size, kind = program["uniforms"][name]
            if kind == SAMPLER_2D:
                unit = program["units"].setdefault(name, len(program["units"]))
                self.BindTextureUnit(unit, value)
                self.Uniform1i(location, unit)
                continue
            width = FLOAT_TYPES.get(kind) or INT_TYPES.get(kind)
            flat = np.ascontiguousarray(np.asarray(value, dtype=np.float32 if kind in FLOAT_TYPES else np.int32).ravel())
            count = len(flat) // width
            if count == 0:
                raise ValueError("floor pictures: no values for the uniform %s" % name)
            getattr(self, "Uniform%d%sv" % (width, "f" if kind in FLOAT_TYPES else "i"))(location, min(count, size), flat.ctypes.data)

    def target(self, width, height):
        key = (width, height)
        if key not in self.targets:
            pair = (C.c_uint * 2)()
            self.CreateTextures(0x0DE1, 2, C.addressof(pair))
            frame = C.c_uint()
            self.CreateFramebuffers(1, C.addressof(frame))
            for index in range(2):
                self.TextureStorage2D(pair[index], 1, 0x8814, width, height)
                self.NamedFramebufferTexture(frame.value, 0x8CE0 + index, pair[index], 0)
            buffers = (C.c_uint * 2)(0x8CE0, 0x8CE1)
            self.NamedFramebufferDrawBuffers(frame.value, 2, C.addressof(buffers))
            self.targets[key] = (frame.value, pair[0], pair[1])
        return self.targets[key]

    def draw(self, program, width, height):
        frame, first, second = self.target(width, height)
        self.BindFramebuffer(0x8D40, frame)
        self.Viewport(0, 0, width, height)
        self.UseProgram(program["id"])
        self.Clear(0x4000)
        self.DrawArrays(4, 0, 3)
        out = []
        for texture in (first, second):
            image = np.empty((height, width, 4), np.float32)
            self.GetTextureImage(texture, 0, 0x1908, 0x1406, image.nbytes, image.ctypes.data)
            out.append(image[::-1].copy())
        error = self.GetError()
        if error:
            raise RuntimeError("floor pictures: OpenGL error %x" % error)
        return out
