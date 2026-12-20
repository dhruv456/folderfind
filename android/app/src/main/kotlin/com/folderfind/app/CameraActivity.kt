package com.folderfind.app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Matrix
import android.os.Bundle
import android.util.Size
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.core.CameraSelector
import androidx.camera.core.FocusMeteringAction
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.core.graphics.scale
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors
import kotlin.math.roundToInt

// The captured bitmap stays in this activity until Use photo. Only a random
// reference crosses the activity boundary, never an image or filesystem path.
class CameraActivity : ComponentActivity() {
    companion object {
        const val DENIED = RESULT_FIRST_USER
        const val INTERRUPTED = RESULT_FIRST_USER + 2
        const val FAILED = RESULT_FIRST_USER + 1
    }

    private lateinit var screenOff: android.content.BroadcastReceiver
    private var requestingPermission = false
    private val protectedCapture by lazy { lockMarker().exists() }
    private val permission = registerForActivityResult(ActivityResultContracts.RequestPermission()) {
        requestingPermission = false
        if (it) startCamera() else finishWith(DENIED)
    }
    private val worker = Executors.newSingleThreadExecutor()
    private val capture by lazy {
        val strategy = ResolutionStrategy(
            Size(2048, 1536), ResolutionStrategy.FALLBACK_RULE_CLOSEST_LOWER_THEN_HIGHER
        )
        ImageCapture.Builder().setResolutionSelector(
            ResolutionSelector.Builder().setResolutionStrategy(strategy).build()
        ).build()
    }
    private lateinit var viewfinder: PreviewView
    private lateinit var review: ImageView
    private lateinit var heading: TextView
    private lateinit var flash: Button
    private lateinit var primary: Button
    private lateinit var retake: Button
    private var photo: Bitmap? = null
    private var hasFlash = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        screenOff = watchScreenOff { interruptCapture() }
        if (protectedCapture && savedInstanceState != null) {
            finishWith(INTERRUPTED)
            return
        }
        buildScreen()
        if (checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
            startCamera()
        } else if (savedInstanceState == null) {
            requestingPermission = true
            permission.launch(Manifest.permission.CAMERA)
        } else {
            finishWith(RESULT_CANCELED)
        }
    }

    private fun button(label: Int, onTap: () -> Unit) = Button(this).apply {
        setText(label)
        isAllCaps = false
        setTextColor(Color.WHITE)
        backgroundTintList = ColorStateList.valueOf(Color.rgb(32, 48, 47))
        setOnClickListener { onTap() }
    }

    private fun buildScreen() {
        val spacing = (12 * resources.displayMetrics.density).roundToInt()
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.BLACK)
        }
        ViewCompat.setOnApplyWindowInsetsListener(root) { view, insets ->
            val safe = insets.getInsets(
                WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout()
            )
            view.setPadding(safe.left + spacing, safe.top, safe.right + spacing, safe.bottom)
            insets
        }
        heading = TextView(this).apply {
            setText(R.string.camera_title)
            textSize = 18f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
        }
        flash = button(R.string.camera_flash_off) {
            val enable = capture.flashMode != ImageCapture.FLASH_MODE_ON
            capture.flashMode = if (enable) ImageCapture.FLASH_MODE_ON else ImageCapture.FLASH_MODE_OFF
            flash.setText(if (enable) R.string.camera_flash_on else R.string.camera_flash_off)
        }.apply { visibility = View.GONE }
        root.addView(LinearLayout(this).apply {
            gravity = Gravity.CENTER_VERTICAL
            addView(button(android.R.string.cancel) { finishWith(RESULT_CANCELED) })
            addView(heading, LinearLayout.LayoutParams(0, -2, 1f))
            addView(flash)
        })
        viewfinder = PreviewView(this).apply {
            scaleType = PreviewView.ScaleType.FIT_CENTER
            contentDescription = getString(R.string.camera_preview)
        }
        review = ImageView(this).apply {
            visibility = View.GONE
            contentDescription = getString(R.string.camera_photo)
            setBackgroundColor(Color.BLACK)
        }
        root.addView(FrameLayout(this).apply {
            addView(viewfinder)
            addView(review)
        }, LinearLayout.LayoutParams(-1, 0, 1f))
        primary = button(R.string.camera_take) {
            val current = photo
            if (current == null) takePhoto() else usePhoto(current)
        }.apply {
            isEnabled = false
            backgroundTintList = ColorStateList.valueOf(Color.rgb(8, 103, 88))
        }
        retake = button(R.string.camera_retake) { showPhoto(null) }.apply { visibility = View.GONE }
        root.addView(LinearLayout(this).apply {
            gravity = Gravity.CENTER
            addView(retake, LinearLayout.LayoutParams(0, -2, 1f))
            addView(primary, LinearLayout.LayoutParams(0, -2, 1f))
        })
        setContentView(root)
    }

    private fun startCamera() {
        val future = ProcessCameraProvider.getInstance(this)
        future.addListener({
            if (isDestroyed || isFinishing) return@addListener
            try {
                val preview = Preview.Builder().build()
                preview.setSurfaceProvider(viewfinder.surfaceProvider)
                val camera = future.get().bindToLifecycle(
                    this, CameraSelector.DEFAULT_BACK_CAMERA, preview, capture
                )
                hasFlash = camera.cameraInfo.hasFlashUnit()
                viewfinder.setOnTouchListener { view, event ->
                    if (event.action == MotionEvent.ACTION_UP && photo == null) {
                        view.performClick()
                        val point = viewfinder.meteringPointFactory.createPoint(event.x, event.y)
                        camera.cameraControl.startFocusAndMetering(FocusMeteringAction.Builder(point).build())
                    }
                    true
                }
                showPhoto(null)
            } catch (_: Exception) {
                finishWith(FAILED)
            }
        }, ContextCompat.getMainExecutor(this))
    }

    private fun showPhoto(bitmap: Bitmap?) {
        photo = bitmap
        review.setImageBitmap(bitmap)
        review.visibility = if (bitmap == null) View.GONE else View.VISIBLE
        flash.visibility = if (bitmap == null && hasFlash) View.VISIBLE else View.GONE
        retake.visibility = review.visibility
        heading.setText(if (bitmap == null) R.string.camera_title else R.string.camera_review)
        primary.setText(if (bitmap == null) R.string.camera_take else R.string.camera_use)
        primary.isEnabled = true
    }

    private fun takePhoto() {
        primary.isEnabled = false
        capture.targetRotation = viewfinder.display.rotation
        capture.takePicture(worker, object : ImageCapture.OnImageCapturedCallback() {
            override fun onCaptureSuccess(image: ImageProxy) {
                val bitmap = try {
                    val source = image.toBitmap().bounded(2048)
                    val rotate = Matrix().apply { postRotate(image.imageInfo.rotationDegrees.toFloat()) }
                    Bitmap.createBitmap(source, 0, 0, source.width, source.height, rotate, true)
                } catch (_: Exception) {
                    null
                } finally {
                    image.close()
                }
                runOnUiThread {
                    if (!isFinishing && !isDestroyed) {
                        if (bitmap == null) finishWith(FAILED) else showPhoto(bitmap)
                    }
                }
            }

            override fun onError(exception: ImageCaptureException) {
                runOnUiThread { finishWith(FAILED) }
            }
        })
    }

    private fun usePhoto(bitmap: Bitmap) {
        primary.isEnabled = false
        primary.setText(R.string.camera_encrypting)
        retake.visibility = View.GONE
        worker.execute {
            val files = photoFiles()
            val reference = try {
                files.stage(bitmap.jpeg(), bitmap.bounded(320).jpeg())
            } catch (_: Exception) {
                null
            }
            runOnUiThread {
                if (reference == null) {
                    finishWith(FAILED)
                } else if (isFinishing || isDestroyed) {
                    // Back can arrive while the worker is still encrypting.
                    Thread { files.delete(reference) }.start()
                } else {
                    setResult(RESULT_OK, Intent().putExtra("reference", reference))
                    finish()
                }
            }
        }
    }

    private fun finishWith(code: Int) {
        if (isFinishing || isDestroyed) return
        setResult(code)
        finish()
    }

    private fun interruptCapture() {
        if (protectedCapture && !isFinishing) {
            window.decorView.visibility = View.INVISIBLE
            finishWith(INTERRUPTED)
        }
    }

    override fun onPause() {
        if (!requestingPermission) interruptCapture()
        super.onPause()
    }

    override fun onStop() {
        interruptCapture()
        super.onStop()
    }

    override fun onDestroy() {
        unregisterReceiver(screenOff)
        super.onDestroy()
        worker.shutdown()
    }
}

private fun Bitmap.bounded(limit: Int): Bitmap {
    val ratio = limit.toDouble() / maxOf(width, height)
    if (ratio >= 1) return this
    return scale((width * ratio).roundToInt(), (height * ratio).roundToInt(), true)
}

// Re-encode pixels only. Do not copy EXIF data from the camera.
private fun Bitmap.jpeg() = ByteArrayOutputStream().use {
    check(compress(Bitmap.CompressFormat.JPEG, 85, it))
    it.toByteArray()
}
