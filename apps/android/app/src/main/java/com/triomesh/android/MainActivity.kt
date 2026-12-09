package com.triomesh.android

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private val StudioBackground = Color(0xFF08090B)
private val StudioPanel = Color(0xFF17191D)
private val StudioAccent = Color(0xFF8B5CF6)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme(colorScheme = darkColorScheme(
                background = StudioBackground,
                surface = StudioPanel,
                primary = StudioAccent,
                onBackground = Color(0xFFF7F7F5),
                onSurface = Color(0xFFF7F7F5)
            )) {
                AndroidStudioRoot()
            }
        }
    }
}

@Composable
private fun AndroidStudioRoot() {
    Surface(modifier = Modifier.fillMaxSize(), color = StudioBackground) {
        Column(
            modifier = Modifier.fillMaxSize().padding(24.dp),
            verticalArrangement = Arrangement.spacedBy(20.dp)
        ) {
            Text("TRIOMESH", color = Color(0xFFF7F7F5), fontSize = 22.sp, fontWeight = FontWeight.Bold)
            Text("ANDROID STUDIO", color = StudioAccent, fontSize = 11.sp, fontWeight = FontWeight.SemiBold)
            Box(
                modifier = Modifier.weight(1f).fillMaxSize().background(StudioPanel),
                contentAlignment = Alignment.Center
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("3D WORKSPACE", color = Color(0xFFF7F7F5), fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
                    Text("Native Android target initialized", color = Color(0xFFA1A1A9), fontSize = 12.sp)
                    Text("Modeling engine integration is the next implementation milestone.", color = Color(0xFFA1A1A9), fontSize = 11.sp)
                }
            }
            Text("ANDROID • NATIVE KOTLIN / COMPOSE", color = Color(0xFFA1A1A9), fontSize = 10.sp)
        }
    }
}
