package com.triomesh.android

import android.content.Context
import android.opengl.GLES20
import android.opengl.GLSurfaceView
import android.opengl.Matrix
import android.os.Bundle
import android.view.MotionEvent
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10

private val Background = Color(0xFF08090B)
private val Panel = Color(0xFF17191D)
private val Accent = Color(0xFF8B5CF6)
private val Muted = Color(0xFFA1A1A9)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme(colorScheme = darkColorScheme(
                background = Background, surface = Panel, primary = Accent,
                onBackground = Color(0xFFF7F7F5), onSurface = Color(0xFFF7F7F5)
            )) { AndroidStudioRoot() }
        }
    }
}

@Composable
private fun AndroidStudioRoot() {
    val renderer = remember { CubeRenderer() }
    val objectCount = remember { mutableIntStateOf(renderer.objectCount) }
    Surface(Modifier.fillMaxSize(), color = Background) {
        Column(Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text("TRIOMESH", color = Color.White, fontSize = 21.sp)
                    Text("ANDROID · MODELING", color = Accent, fontSize = 10.sp, letterSpacing = 1.5.sp)
                }
                Text("OBJECT MODE", color = Muted, fontSize = 10.sp)
            }
            Box(Modifier.weight(1f).fillMaxWidth().background(Panel, RoundedCornerShape(16.dp))) {
                AndroidView(modifier = Modifier.fillMaxSize(), factory = { context -> InteractiveGLView(context, renderer) })
                Text("DRAG TO ORBIT  ·  PINCH TO ZOOM", Modifier.align(Alignment.BottomCenter).padding(12.dp), color = Muted, fontSize = 9.sp)
            }
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Button(onClick = { renderer.addCube(); objectCount.intValue = renderer.objectCount }, modifier = Modifier.weight(1f), colors = ButtonDefaults.buttonColors(containerColor = Accent)) { Text("＋  Add Cube") }
                Button(onClick = { renderer.reset() }, modifier = Modifier.weight(1f), colors = ButtonDefaults.buttonColors(containerColor = Panel, contentColor = Color.White)) { Text("Reset View") }
            }
            Text("NATIVE OPENGL ES 2.0  ·  " + objectCount.intValue + " OBJECT(S)", color = Muted, fontSize = 9.sp)
        }
    }
}

private class InteractiveGLView(context: Context, private val cubeRenderer: CubeRenderer) : GLSurfaceView(context) {
    private var lastX = 0f
    private var lastY = 0f
    private var lastDistance = 0f
    init {
        setEGLContextClientVersion(2)
        setRenderer(cubeRenderer)
        renderMode = RENDERMODE_CONTINUOUSLY
    }
    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> { lastX = event.x; lastY = event.y; return true }
            MotionEvent.ACTION_POINTER_DOWN -> { if (event.pointerCount >= 2) lastDistance = distance(event); return true }
            MotionEvent.ACTION_MOVE -> {
                if (event.pointerCount >= 2) {
                    val next = distance(event)
                    if (lastDistance > 0f) cubeRenderer.zoom((lastDistance - next) * 0.008f)
                    lastDistance = next
                } else {
                    cubeRenderer.orbit((event.x - lastX) * 0.6f, (event.y - lastY) * 0.6f)
                }
                lastX = event.x; lastY = event.y
                return true
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_POINTER_UP, MotionEvent.ACTION_CANCEL -> { lastDistance = 0f; return true }
        }
        return true
    }
    private fun distance(event: MotionEvent): Float {
        val dx = event.getX(0) - event.getX(1)
        val dy = event.getY(0) - event.getY(1)
        return kotlin.math.sqrt(dx * dx + dy * dy)
    }
}

private class CubeRenderer : GLSurfaceView.Renderer {
    @Volatile private var rotationX = -22f
    @Volatile private var rotationY = 32f
    @Volatile private var cameraDistance = 5.5f
    @Volatile var objectCount = 1
        private set
    private var program = 0
    private lateinit var vertices: FloatBuffer
    private val projection = FloatArray(16)
    private val view = FloatArray(16)
    private val model = FloatArray(16)
    private val mvp = FloatArray(16)
    private val cube = floatArrayOf(
        -1f,-1f,1f, 1f,-1f,1f, 1f,1f,1f, -1f,-1f,1f, 1f,1f,1f, -1f,1f,1f,
        1f,-1f,-1f, -1f,-1f,-1f, -1f,1f,-1f, 1f,-1f,-1f, -1f,1f,-1f, 1f,1f,-1f,
        -1f,1f,1f, 1f,1f,1f, 1f,1f,-1f, -1f,1f,1f, 1f,1f,-1f, -1f,1f,-1f,
        -1f,-1f,-1f, 1f,-1f,-1f, 1f,-1f,1f, -1f,-1f,-1f, 1f,-1f,1f, -1f,-1f,1f,
        1f,-1f,1f, 1f,-1f,-1f, 1f,1f,-1f, 1f,-1f,1f, 1f,1f,-1f, 1f,1f,1f,
        -1f,-1f,-1f, -1f,-1f,1f, -1f,1f,1f, -1f,-1f,-1f, -1f,1f,1f, -1f,1f,-1f
    )
    init { vertices = ByteBuffer.allocateDirect(cube.size * 4).order(ByteOrder.nativeOrder()).asFloatBuffer().apply { put(cube); position(0) } }
    fun orbit(dx: Float, dy: Float) { rotationY += dx; rotationX = (rotationX + dy).coerceIn(-85f, 85f) }
    fun zoom(delta: Float) { cameraDistance = (cameraDistance + delta).coerceIn(2.5f, 12f) }
    fun addCube() { objectCount = (objectCount + 1).coerceAtMost(12) }
    fun reset() { rotationX = -22f; rotationY = 32f; cameraDistance = 5.5f }
    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        GLES20.glClearColor(0.035f,0.04f,0.05f,1f)
        val vertex = "attribute vec4 aPosition; uniform mat4 uMVP; void main(){ gl_Position=uMVP*aPosition; }"
        val fragment = "precision mediump float; uniform vec4 uColor; void main(){ gl_FragColor=uColor; }"
        val vs = shader(GLES20.GL_VERTEX_SHADER, vertex)
        val fs = shader(GLES20.GL_FRAGMENT_SHADER, fragment)
        program = GLES20.glCreateProgram().also { GLES20.glAttachShader(it,vs); GLES20.glAttachShader(it,fs); GLES20.glLinkProgram(it) }
        GLES20.glEnable(GLES20.GL_DEPTH_TEST)
    }
    private fun shader(type: Int, source: String): Int = GLES20.glCreateShader(type).also { GLES20.glShaderSource(it,source); GLES20.glCompileShader(it) }
    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
        GLES20.glViewport(0,0,width,height)
        Matrix.perspectiveM(projection,0,45f,width.toFloat()/height.coerceAtLeast(1),0.1f,100f)
    }
    override fun onDrawFrame(gl: GL10?) {
        GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT or GLES20.GL_DEPTH_BUFFER_BIT)
        Matrix.setLookAtM(view,0,0f,0f,cameraDistance,0f,0f,0f,0f,1f,0f)
        GLES20.glUseProgram(program)
        val position = GLES20.glGetAttribLocation(program,"aPosition")
        val matrix = GLES20.glGetUniformLocation(program,"uMVP")
        val color = GLES20.glGetUniformLocation(program,"uColor")
        GLES20.glEnableVertexAttribArray(position)
        vertices.position(0)
        GLES20.glVertexAttribPointer(position,3,GLES20.GL_FLOAT,false,0,vertices)
        for (index in 0 until objectCount) {
            Matrix.setIdentityM(model,0)
            Matrix.translateM(model,0,(index % 4 - 1.5f) * 1.7f, (index / 4) * 1.7f,0f)
            Matrix.rotateM(model,0,rotationX,1f,0f,0f)
            Matrix.rotateM(model,0,rotationY,0f,1f,0f)
            Matrix.multiplyMM(mvp,0,view,0,model,0)
            Matrix.multiplyMM(mvp,0,projection,0,mvp,0)
            GLES20.glUniformMatrix4fv(matrix,1,false,mvp,0)
            GLES20.glUniform4f(color,0.55f,0.36f,0.95f,1f)
            GLES20.glDrawArrays(GLES20.GL_TRIANGLES,0,36)
        }
        GLES20.glDisableVertexAttribArray(position)
    }
}
