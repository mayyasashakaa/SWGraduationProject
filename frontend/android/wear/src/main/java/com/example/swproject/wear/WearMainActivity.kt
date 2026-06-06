package com.example.swproject.wear

import android.content.Context
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import com.google.android.gms.wearable.DataClient
import com.google.android.gms.wearable.DataEventBuffer
import com.google.android.gms.wearable.DataMapItem
import com.google.android.gms.wearable.Wearable

class WearMainActivity : ComponentActivity(), DataClient.OnDataChangedListener {

    private lateinit var api: FinesseWearApi

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        api = FinesseWearApi(this)

        setContent {
            MainTabView(api)
        }
    }

    override fun onResume() {
        super.onResume()
        Wearable.getDataClient(this).addListener(this)
        api.fetchDashboard()
        api.fetchCoachTip()
    }

    override fun onPause() {
        super.onPause()
        Wearable.getDataClient(this).removeListener(this)
    }

    override fun onDataChanged(dataEvents: DataEventBuffer) {
        val prefs = getSharedPreferences("wear_prefs", Context.MODE_PRIVATE)
        for (event in dataEvents) {
            if (event.dataItem.uri.path == "/auth_token") {
                val dataMap = DataMapItem.fromDataItem(event.dataItem).dataMap
                val token = dataMap.getString("token")
                val apiBase = dataMap.getString("apiBase")
                
                prefs.edit()
                    .putString("token", token)
                    .putString("apiBase", apiBase)
                    .apply()
                    
                runOnUiThread {
                    api.fetchDashboard()
                    api.fetchCoachTip()
                }
            }
        }
    }
}
