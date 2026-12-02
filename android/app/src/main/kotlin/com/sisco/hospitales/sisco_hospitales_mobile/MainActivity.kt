package com.sisco.hospitales.sisco_hospitales_mobile

import android.Manifest
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import android.provider.Settings
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.core.view.WindowCompat
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.codescanner.GmsBarcodeScannerOptions
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterFragmentActivity() {
    private var permisoResult: MethodChannel.Result? = null
    private var permisosPedidos: List<String> = emptyList()
    private var camaraResult: MethodChannel.Result? = null
    private var fotoResult: MethodChannel.Result? = null
    private var fotoArchivo: File? = null
    private var qrResult: MethodChannel.Result? = null

    private val tomarFoto = registerForActivityResult(
        ActivityResultContracts.StartActivityForResult(),
    ) { resultado ->
        val archivo = fotoArchivo
        val ruta = when {
            archivo != null && archivo.exists() && archivo.length() > 0L -> archivo.absolutePath
            archivo != null && guardarMiniatura(resultado.data, archivo) -> archivo.absolutePath
            else -> null
        }
        fotoResult?.success(ruta)
        fotoResult = null
        fotoArchivo = null
    }

    private val pedirPermisos = registerForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions(),
    ) { concedidos ->
        val respuesta = permisosPedidos.associateWith { permiso ->
            concedidos[permiso] == true || tiene(permiso)
        }
        permisoResult?.success(respuesta)
        permisoResult = null
        permisosPedidos = emptyList()
    }

    private val pedirCamara = registerForActivityResult(
        ActivityResultContracts.RequestPermission(),
    ) { concedido ->
        val explicar = ActivityCompat.shouldShowRequestPermissionRationale(this, Manifest.permission.CAMERA)
        val estado = when {
            concedido || tiene(Manifest.permission.CAMERA) -> "concedido"
            explicar -> "denegado"
            else -> "bloqueado"
        }
        camaraResult?.success(estado)
        camaraResult = null
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, true)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sisco/permisos")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pedir" -> pedir(call.arguments, result)
                    "pedirCamara" -> pedirSoloCamara(result)
                    "tomarFoto" -> abrirCamaraDelTelefono(result)
                    "leerQr" -> abrirLectorQr(result)
                    "ajustes" -> {
                        val intent = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.fromParts("package", packageName, null),
                        )
                        startActivity(intent)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun abrirLectorQr(result: MethodChannel.Result) {
        if (qrResult != null) {
            result.error("ocupado", "El lector de QR ya está abierto.", null)
            return
        }
        qrResult = result
        try {
            val opciones = GmsBarcodeScannerOptions.Builder()
                .setBarcodeFormats(Barcode.FORMAT_QR_CODE)
                .enableAutoZoom()
                .build()
            GmsBarcodeScanning.getClient(this, opciones)
                .startScan()
                .addOnSuccessListener { codigo -> terminarQr(codigo.rawValue) }
                .addOnCanceledListener { terminarQr(null) }
                .addOnFailureListener { error -> terminarQr(null, error.message ?: "sin lector") }
        } catch (exception: Exception) {
            terminarQr(null, exception.message ?: "sin lector")
        }
    }

    private fun terminarQr(valor: String?, error: String? = null) {
        val pendiente = qrResult ?: return
        qrResult = null
        if (error != null) pendiente.error("sin_lector", error, null)
        else pendiente.success(valor)
    }

    private fun abrirCamaraDelTelefono(result: MethodChannel.Result) {
        if (fotoResult != null) {
            result.error("ocupado", "La cámara del teléfono ya está abierta.", null)
            return
        }
        val archivo = File(cacheDir, "qr-${System.currentTimeMillis()}.jpg")
        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", archivo)
        val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
            putExtra(MediaStore.EXTRA_OUTPUT, uri)
            clipData = ClipData.newRawUri("", uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
        }
        val destinos = packageManager.queryIntentActivities(intent, PackageManager.MATCH_DEFAULT_ONLY)
        for (destino in destinos) {
            grantUriPermission(
                destino.activityInfo.packageName,
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
        }
        fotoArchivo = archivo
        fotoResult = result
        try {
            tomarFoto.launch(intent)
        } catch (exception: Exception) {
            fotoResult = null
            fotoArchivo = null
            result.success(null)
        }
    }

    private fun guardarMiniatura(data: Intent?, archivo: File): Boolean {
        val mapa = data?.extras?.get("data")
        if (mapa !is Bitmap) return false
        return try {
            FileOutputStream(archivo).use { salida ->
                mapa.compress(Bitmap.CompressFormat.JPEG, 95, salida)
            }
            archivo.length() > 0L
        } catch (_: Exception) {
            false
        }
    }

    private fun pedirSoloCamara(result: MethodChannel.Result) {
        if (tiene(Manifest.permission.CAMERA)) {
            result.success("concedido")
            return
        }
        if (permisoResult != null || camaraResult != null) {
            result.error("ocupado", "Ya hay una solicitud de permisos en pantalla.", null)
            return
        }
        camaraResult = result
        pedirCamara.launch(Manifest.permission.CAMERA)
    }

    private fun pedir(arguments: Any?, result: MethodChannel.Result) {
        val pedidos = (arguments as? List<*>)
            ?.map { it.toString() }
            ?.filter { it != Manifest.permission.CAMERA && visible(it) }
            ?.distinct()
            ?: emptyList()
        if (pedidos.isEmpty()) {
            result.success(emptyMap<String, Boolean>())
            return
        }
        val faltan = pedidos.filter { !tiene(it) }
        if (faltan.isEmpty()) {
            result.success(pedidos.associateWith { true })
            return
        }
        if (permisoResult != null || camaraResult != null) {
            result.error("ocupado", "Ya hay una solicitud de permisos en pantalla.", null)
            return
        }
        permisosPedidos = pedidos
        permisoResult = result
        pedirPermisos.launch(faltan.toTypedArray())
    }

    private fun tiene(permiso: String): Boolean {
        return ContextCompat.checkSelfPermission(this, permiso) == PackageManager.PERMISSION_GRANTED
    }

    private fun visible(permiso: String): Boolean {
        if (permiso == Manifest.permission.POST_NOTIFICATIONS && Build.VERSION.SDK_INT < 33) {
            return false
        }
        return true
    }
}
