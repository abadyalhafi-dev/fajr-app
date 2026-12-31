package com.example.fajr_app

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.SystemClock
import io.flutter.plugin.common.EventChannel
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.asin
import kotlin.math.atan2
import kotlin.math.sqrt

/**
 * Sends the phone's direction to the Qibla screen, measured from TRUE north.
 *
 * A phone's compass points to magnetic north, which differs from true north by
 * an amount that depends on the place (2.6 degrees in Doha). Android knows the
 * difference for every place on earth, and also how strong the magnetic field
 * should be there. A very different strength means that metal or a magnet is
 * bending the compass.
 *
 * Each event is a list: direction in degrees, measured field strength, expected
 * field strength (both in microtesla), and the sensor's own accuracy, 0 to 3.
 */
class CompassStream(context: Context) : EventChannel.StreamHandler, SensorEventListener {
    private val sensors =
        context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val rotationSensor = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
    private val magneticSensor = sensors.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

    private var sink: EventChannel.EventSink? = null
    private var declination = 0.0
    private var expectedStrength = 0.0

    private var strength = 0.0
    private var accuracy = SensorManager.SENSOR_STATUS_ACCURACY_HIGH

    // The direction is smoothed as a point on a circle, so that passing north
    // (359 to 0) causes no jump.
    private var smoothEast = 0.0
    private var smoothNorth = 0.0
    private var hasDirection = false
    private var lastSent = 0L

    private val matrix = FloatArray(9)
    private val rotation = FloatArray(4)

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        stop()
        if (events == null) return
        if (rotationSensor == null || magneticSensor == null) {
            events.error("no_compass", "This phone has no compass", null)
            return
        }
        val place = arguments as? Map<*, *>
        val latitude = (place?.get("lat") as? Number)?.toFloat() ?: 0f
        val longitude = (place?.get("lng") as? Number)?.toFloat() ?: 0f
        val field = GeomagneticField(latitude, longitude, 0f, System.currentTimeMillis())
        declination = field.declination.toDouble()
        expectedStrength = field.fieldStrength / 1000.0

        strength = 0.0
        hasDirection = false
        sink = events
        sensors.registerListener(this, magneticSensor, SAMPLE_MICROS)
        sensors.registerListener(this, rotationSensor, SAMPLE_MICROS)
    }

    override fun onCancel(arguments: Any?) = stop()

    fun stop() {
        sensors.unregisterListener(this)
        sink = null
    }

    override fun onAccuracyChanged(sensor: Sensor?, newAccuracy: Int) {
        if (sensor?.type == Sensor.TYPE_MAGNETIC_FIELD) accuracy = newAccuracy
    }

    override fun onSensorChanged(event: SensorEvent) {
        when (event.sensor.type) {
            Sensor.TYPE_MAGNETIC_FIELD -> onField(event)
            Sensor.TYPE_ROTATION_VECTOR -> onRotation(event)
        }
    }

    private fun onField(event: SensorEvent) {
        accuracy = event.accuracy
        val x = event.values[0].toDouble()
        val y = event.values[1].toDouble()
        val z = event.values[2].toDouble()
        val now = sqrt(x * x + y * y + z * z)
        strength = if (strength == 0.0) now else strength + 0.1 * (now - strength)
    }

    private fun onRotation(event: SensorEvent) {
        // Some Samsung phones send five numbers, which Android's own function
        // refuses on old versions. The first four are enough.
        if (event.values.size < 4) {
            SensorManager.getRotationMatrixFromVector(matrix, event.values)
        } else {
            System.arraycopy(event.values, 0, rotation, 0, 4)
            SensorManager.getRotationMatrixFromVector(matrix, rotation)
        }

        // The matrix turns phone directions into (east, north, up). Lying flat,
        // the direction is where the top edge points. Held upright, it is where
        // the back of the phone points.
        val topUp = asin(matrix[7].toDouble().coerceIn(-1.0, 1.0))
        val east: Double
        val north: Double
        if (abs(topUp) < PI / 4) {
            east = matrix[1].toDouble()
            north = matrix[4].toDouble()
        } else {
            val side = if (topUp > 0) -1.0 else 1.0
            east = side * matrix[2]
            north = side * matrix[5]
        }
        val length = sqrt(east * east + north * north)
        if (length < 0.05) return // no usable direction in this position

        if (hasDirection) {
            smoothEast += SMOOTHING * (east / length - smoothEast)
            smoothNorth += SMOOTHING * (north / length - smoothNorth)
        } else {
            smoothEast = east / length
            smoothNorth = north / length
            hasDirection = true
        }

        val time = SystemClock.elapsedRealtime()
        if (time - lastSent < SEND_EVERY_MS || strength == 0.0) return
        lastSent = time

        val magnetic = atan2(smoothEast, smoothNorth) * 180 / PI
        val trueDirection = ((magnetic + declination) % 360 + 360) % 360
        sink?.success(
            listOf(trueDirection, strength, expectedStrength, accuracy.toDouble())
        )
    }

    private companion object {
        const val SAMPLE_MICROS = 20_000
        const val SEND_EVERY_MS = 33L
        const val SMOOTHING = 0.15
    }
}
