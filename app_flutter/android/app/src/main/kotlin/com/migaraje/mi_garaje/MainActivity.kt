package com.migaraje.mi_garaje

import android.net.Uri
import android.util.Log
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Lectura de texto de fotos (SOAT / tecnomecánica) con ML Kit, sin
        // plugin de Flutter para no afectar el build de iOS.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "recognizeText") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val path = call.argument<String>("path")
                if (path == null) {
                    result.error("bad_args", "Falta la ruta de la imagen", null)
                    return@setMethodCallHandler
                }
                try {
                    // fromFilePath respeta la rotación EXIF de la foto.
                    val image = InputImage.fromFilePath(this, Uri.fromFile(File(path)))
                    val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                    recognizer.process(image)
                        .addOnSuccessListener { text -> result.success(text.text) }
                        .addOnFailureListener { e ->
                            Log.e(TAG, "Fallo al leer texto", e)
                            result.error("ocr_failed", e.message, null)
                        }
                        .addOnCompleteListener { recognizer.close() }
                } catch (e: Exception) {
                    Log.e(TAG, "Fallo al leer texto", e)
                    result.error("ocr_failed", e.message, null)
                }
            }
    }

    companion object {
        private const val CHANNEL = "mi_garaje/text_recognition"
        private const val TAG = "MiGarajeOCR"
    }
}
