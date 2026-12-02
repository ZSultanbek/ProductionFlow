package kz.kbtu.productionflow

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createScheduleChannel()
    }

    // Android files every notification under a channel that the person can
    // switch off or silence in system settings. The server sends pushes on
    // this one (backend/internal/push: AndroidChannel). Creating a channel that
    // already exists does nothing, so this is safe on every launch.
    private fun createScheduleChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            "schedule_changes",
            "Schedule changes",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "A shooting day you are on moved: new date, call time or place."
        }
        getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
    }
}
