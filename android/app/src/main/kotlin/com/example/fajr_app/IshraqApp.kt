package com.example.fajr_app

import android.app.Application

/** Android starts this before anything else, also when an alarm wakes the app. */
class IshraqApp : Application() {
    override fun onCreate() {
        super.onCreate()
        RingGuard.start(this)
    }
}
