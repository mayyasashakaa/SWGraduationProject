package com.example.swproject

import android.content.SharedPreferences
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.google.android.gms.wearable.DataClient
import com.google.android.gms.wearable.DataEvent
import com.google.android.gms.wearable.DataEventBuffer
import com.google.android.gms.wearable.DataMapItem
import com.google.android.gms.wearable.Wearable

class MainActivity : FlutterActivity(), DataClient.OnDataChangedListener {

    private val CHANNEL = "com.finesse/wear_session"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            if (call.method == "sync") {
                val token = call.argument<String>("token") ?: ""
                val apiBase = call.argument<String>("apiBase") ?: ""

                saveTokenAndApiBase(token, apiBase)

                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        Wearable.getDataClient(this).addListener(this)
    }

    override fun onPause() {
        super.onPause()
        Wearable.getDataClient(this).removeListener(this)
    }

    override fun onDataChanged(dataEvents: DataEventBuffer) {
        for (event in dataEvents) {
            if (event.type == DataEvent.TYPE_CHANGED && event.dataItem.uri.path == "/auth_token") {
                val dataMapItem = DataMapItem.fromDataItem(event.dataItem)
                val token = dataMapItem.dataMap.getString("token") ?: ""
                val apiBase = dataMapItem.dataMap.getString("apiBase") ?: ""

                saveTokenAndApiBase(token, apiBase)
            }
        }
    }

    private fun saveTokenAndApiBase(token: String, apiBase: String) {
        val prefs: SharedPreferences = getSharedPreferences(
            "FlutterSharedPreferences",
            MODE_PRIVATE
        )
        prefs.edit()
            .putString("flutter.finesse_auth_token", token)
            .putString("flutter.finesse_api_base_url", apiBase)
            .apply()
    }
}
