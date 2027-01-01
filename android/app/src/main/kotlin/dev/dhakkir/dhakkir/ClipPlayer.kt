package dev.dhakkir.dhakkir

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.util.Log

/** Plays one Flutter asset at a time while holding audio focus. */
class ClipPlayer(private val context: Context) {
    private val audio = context.getSystemService(AudioManager::class.java)
    private var player: MediaPlayer? = null
    private var onEnd: (() -> Unit)? = null
    private var focus: AudioFocusRequest? = null
    private val focusListener = AudioManager.OnAudioFocusChangeListener { change ->
        // A call or another player took over. Being ducked is fine.
        if (change == AudioManager.AUDIOFOCUS_LOSS || change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) end()
    }

    /** [onEnd] runs when the clip is over, interrupted or unplayable, but not after [stop]. */
    fun play(asset: String, volume: Float, focusHint: Int, focusRequired: Boolean, onEnd: () -> Unit) {
        stop()
        this.onEnd = onEnd
        if (!requestFocus(focusHint) && focusRequired) return end()
        try {
            player = MediaPlayer().apply {
                setAudioAttributes(ATTRIBUTES)
                context.assets.openFd("flutter_assets/$asset").use {
                    setDataSource(it.fileDescriptor, it.startOffset, it.length)
                }
                setVolume(volume, volume)
                setOnPreparedListener { it.start() }
                setOnCompletionListener { end() }
                setOnErrorListener { _, _, _ -> end(); true }
                prepareAsync()
            }
            playing += this
        } catch (e: Exception) { // Missing asset or no usable codec.
            Log.w("dhakkir", "Cannot play $asset: $e")
            end()
        }
    }

    fun stop() {
        onEnd = null
        player?.release()
        player = null
        playing -= this
        abandonFocus()
    }

    private fun end() {
        val callback = onEnd
        stop()
        callback?.invoke()
    }

    @Suppress("DEPRECATION")
    private fun requestFocus(hint: Int): Boolean {
        val result = if (Build.VERSION.SDK_INT >= 26) {
            val request = AudioFocusRequest.Builder(hint)
                .setAudioAttributes(ATTRIBUTES)
                .setOnAudioFocusChangeListener(focusListener)
                .build()
            focus = request
            audio.requestAudioFocus(request)
        } else {
            audio.requestAudioFocus(focusListener, AudioManager.STREAM_MUSIC, hint)
        }
        return result == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
    }

    @Suppress("DEPRECATION")
    private fun abandonFocus() {
        if (Build.VERSION.SDK_INT >= 26) focus?.let(audio::abandonAudioFocusRequest)
        else audio.abandonAudioFocus(focusListener)
        focus = null
    }

    companion object {
        private val ATTRIBUTES = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        private val playing = mutableSetOf<ClipPlayer>()

        /** True while any clip of this app is being played. */
        val inUse get() = playing.isNotEmpty()
    }
}
