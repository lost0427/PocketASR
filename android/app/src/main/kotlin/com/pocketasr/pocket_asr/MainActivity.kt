package com.pocketasr.pocket_asr

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var audioDecodeChannel: AudioDecodeChannel? = null
    private var audioPickerChannel: AudioPickerChannel? = null
    private var textExportChannel: TextExportChannel? = null
    private var backupChannel: BackupChannel? = null
    private var pairLinkChannel: PairLinkChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AndroidColorsChannel.install(flutterEngine.dartExecutor.binaryMessenger, applicationContext)
        audioDecodeChannel = AudioDecodeChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            applicationContext,
        ).also { it.install() }
        audioPickerChannel = AudioPickerChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            this,
        ).also { it.install() }
        textExportChannel = TextExportChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            this,
        ).also { it.install() }
        backupChannel = BackupChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            this,
        ).also { it.install() }
        pairLinkChannel = PairLinkChannel(
            flutterEngine.dartExecutor.binaryMessenger,
        ).also { it.install() }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        deliverPairLink(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        deliverPairLink(intent)
    }

    private fun deliverPairLink(intent: Intent?) {
        val data = intent?.dataString ?: return
        if (data.startsWith("pocketasr://")) pairLinkChannel?.deliver(data)
    }

    @Deprecated("Deprecated in Android; required by the SAF result bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (textExportChannel?.onActivityResult(requestCode, resultCode, data) == true) return
        if (backupChannel?.onActivityResult(requestCode, resultCode, data) == true) return
        if (audioPickerChannel?.onActivityResult(requestCode, resultCode, data) == true) return
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        audioPickerChannel?.shutdown()
        audioPickerChannel = null
        textExportChannel?.shutdown()
        textExportChannel = null
        backupChannel?.shutdown()
        backupChannel = null
        pairLinkChannel?.shutdown()
        pairLinkChannel = null
        audioDecodeChannel?.shutdown()
        audioDecodeChannel = null
        super.onDestroy()
    }
}
