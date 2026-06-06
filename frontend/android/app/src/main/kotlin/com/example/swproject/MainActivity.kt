package com.example.swproject

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.google.android.gms.wearable.Wearable
import com.google.android.gms.wearable.PutDataMapRequest

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.finesse/wear_session"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "sync") {
                val token = call.argument<String>("token") ?: ""
                val apiBase = call.argument<String>("apiBase") ?: ""
                
                val dataClient = Wearable.getDataClient(this)
                val putDataMapReq = PutDataMapRequest.create("/auth_token")
                putDataMapReq.dataMap.putString("token", token)
                putDataMapReq.dataMap.putString("apiBase", apiBase)
                putDataMapReq.dataMap.putLong("timestamp", System.currentTimeMillis())
                
                val putDataReq = putDataMapReq.asPutDataRequest()
                putDataReq.setUrgent()
                dataClient.putDataItem(putDataReq)
                
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }
}
