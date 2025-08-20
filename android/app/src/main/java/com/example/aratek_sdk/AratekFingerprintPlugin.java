package com.example.aratek_sdk;

import android.content.Context;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

import cn.com.aratek.fp.Bione;
import cn.com.aratek.fp.FingerprintScanner;
import cn.com.aratek.fp.FingerprintImage;
import cn.com.aratek.dev.Terminal;
import cn.com.aratek.util.Result; // only needed for identify() and extractFeature()

import java.io.File;
import java.util.HashMap;
import java.util.Map;
import java.util.ArrayList;
import java.util.List;

public class AratekFingerprintPlugin implements FlutterPlugin, MethodChannel.MethodCallHandler {
    private static final String CHANNEL = "aratek_fingerprint";
    private MethodChannel channel;
    private Context context;
    private FingerprintScanner fingerprintScanner;
    private boolean isInitialized = false;

    @Override
    public void onAttachedToEngine(FlutterPluginBinding flutterPluginBinding) {
        channel = new MethodChannel(flutterPluginBinding.getBinaryMessenger(), CHANNEL);
        channel.setMethodCallHandler(this);
        context = flutterPluginBinding.getApplicationContext();
    }

    @Override
    public void onMethodCall(MethodCall call, MethodChannel.Result result) {
        switch (call.method) {
            case "initializeSDK":
                runAsync(() -> initializeSDK(result));
                break;
            case "enrollFingerprint":
                Integer enrollId = call.argument("id");
                runAsync(() -> enrollFingerprint(enrollId, result));
                break;
            case "verifyFingerprint":
                Integer verifyId = call.argument("id");
                runAsync(() -> verifyFingerprint(verifyId, result));
                break;
            case "identifyFingerprint":
                runAsync(() -> identifyFingerprint(result));
                break;
            case "getSdkVersion":
                runAsync(() -> getSdkVersion(result));
                break;
            case "getEnrolledCount":
                runAsync(() -> getEnrolledCount(result));
                break;
            case "deleteFingerprint":
                Integer deleteId = call.argument("id");
                runAsync(() -> deleteFingerprint(deleteId, result));
                break;
            case "clearDatabase":
                runAsync(() -> clearDatabase(result));
                break;
            case "getFreeId":
                runAsync(() -> getFreeId(result));
                break;
            case "cleanup":
                runAsync(() -> cleanup(result));
                break;
            default:
                result.notImplemented();
                break;
        }
    }

    private void initializeSDK(MethodChannel.Result result) {
        try {
            fingerprintScanner = FingerprintScanner.getInstance();
            fingerprintScanner.powerOn(); // ignore errors
            int openResult = fingerprintScanner.open();
            if (openResult != FingerprintScanner.RESULT_OK) {
                fingerprintScanner.powerOff();
                result.error("INIT_ERROR", "Failed to open fingerprint scanner: " + openResult, null);
                return;
            }

            String dbPath = new File(context.getFilesDir(), "fp.db").getAbsolutePath();
            int bioneResult = Bione.initialize(context, dbPath);

            if (bioneResult != Bione.RESULT_OK) {
                cleanup(null);
                result.error("BIONE_INIT_ERROR", "Failed to initialize Bione: " + bioneResult, null);
                return;
            }

            isInitialized = true;

            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("message", "SDK initialized successfully");
            response.put("dbPath", dbPath);
            response.put("sdkVersion", Terminal.getSdkVersion());

            result.success(response);

        } catch (Exception e) {
            result.error("EXCEPTION", "Initialization failed: " + e.getMessage(), null);
        }
    }

    private void enrollFingerprint(Integer id, MethodChannel.Result result) {
        if (!isInitialized) {
            result.error("NOT_INITIALIZED", "SDK not initialized", null);
            return;
        }
        try {
            if (id == null) {
                int freeId = Bione.getFreeID();
                if (freeId < 0) {
                    result.error("NO_FREE_ID", "No free ID available: " + freeId, null);
                    return;
                }
                id = freeId;
            }

            boolean isFree = Bione.isFreeID(id);
            if (!isFree) {
                result.error("ID_OCCUPIED", "ID " + id + " is already enrolled", null);
                return;
            }

            List<byte[]> features = new ArrayList<>();
            int captureCount = 0;
            int maxAttempts = 5;

            while (features.size() < 3 && captureCount < maxAttempts) {
                byte[] feature = captureFingerprint();
                if (feature != null) features.add(feature);
                captureCount++;
            }

            if (features.size() < 3) {
                result.error("INSUFFICIENT_CAPTURES", "Could not capture enough fingerprint samples", null);
                return;
            }

            Result templateResult = Bione.makeTemplate(
                    features.get(0),
                    features.get(1),
                    features.get(2)
            );
            if (templateResult.error != Bione.RESULT_OK) {
                result.error("TEMPLATE_CREATION_FAILED", "Failed: " + templateResult.error, null);
                return;
            }

            byte[] template = (byte[]) templateResult.data;
            int enrollResult = Bione.enroll(id, template);

            if (enrollResult == Bione.RESULT_OK) {
                Map<String, Object> response = new HashMap<>();
                response.put("id", id);
                response.put("success", true);
                response.put("captureCount", features.size());
                result.success(response);
            } else {
                result.error("ENROLL_FAILED", "Enrollment failed: " + enrollResult, null);
            }

        } catch (Exception e) {
            result.error("EXCEPTION", "Enrollment exception: " + e.getMessage(), null);
        }
    }

    private void verifyFingerprint(Integer id, MethodChannel.Result result) {
        if (!isInitialized) {
            result.error("NOT_INITIALIZED", "SDK not initialized", null);
            return;
        }
        if (id == null) {
            result.error("INVALID_PARAMETER", "ID cannot be null", null);
            return;
        }
        try {
            byte[] feature = captureFingerprint();
            if (feature == null) {
                result.error("CAPTURE_FAILED", "Failed to capture fingerprint", null);
                return;
            }

            Result verifyResult = Bione.verify(id, feature);

            Map<String, Object> response = new HashMap<>();
            if (verifyResult.error == Bione.RESULT_OK) {
                response.put("matched", (Boolean) verifyResult.data);
            } else {
                response.put("matched", false);
            }
            response.put("id", id);
            response.put("errorCode", verifyResult.error);

            result.success(response);

        } catch (Exception e) {
            result.error("EXCEPTION", "Verification exception: " + e.getMessage(), null);
        }
    }


    private void identifyFingerprint(MethodChannel.Result result) {
        if (!isInitialized) {
            result.error("NOT_INITIALIZED", "SDK not initialized", null);
            return;
        }
        try {
            byte[] feature = captureFingerprint();
            if (feature == null) {
                result.error("CAPTURE_FAILED", "Failed to capture fingerprint", null);
                return;
            }

            int identifyResult = Bione.identify(feature);

            Map<String, Object> response = new HashMap<>();
            if (identifyResult >= 0) {
                // Non-negative means a valid enrolled ID was matched
                response.put("matched", true);
                response.put("id", identifyResult);
                response.put("errorCode", Bione.RESULT_OK);
            } else {
                // Negative means an error code (e.g. no match found)
                response.put("matched", false);
                response.put("id", null);
                response.put("errorCode", identifyResult);
            }
            result.success(response);


        } catch (Exception e) {
            result.error("EXCEPTION", "Identification exception: " + e.getMessage(), null);
        }
    }

    private void getEnrolledCount(MethodChannel.Result result) {
        if (!isInitialized) {
            result.error("NOT_INITIALIZED", "SDK not initialized", null);
            return;
        }
        try {
            int count = Bione.getEnrolledCount();
            if (count >= 0) {
                result.success(count);
            } else {
                result.error("GET_COUNT_FAILED", "Failed to get count: " + count, null);
            }
        } catch (Exception e) {
            result.error("EXCEPTION", "Get count exception: " + e.getMessage(), null);
        }
    }

    private void deleteFingerprint(Integer id, MethodChannel.Result result) {
        if (!isInitialized) {
            result.error("NOT_INITIALIZED", "SDK not initialized", null);
            return;
        }
        if (id == null) {
            result.error("INVALID_PARAMETER", "ID cannot be null", null);
            return;
        }
        try {
            int deleteResult = Bione.delete(id);
            Map<String, Object> response = new HashMap<>();
            response.put("success", deleteResult == Bione.RESULT_OK);
            response.put("id", id);
            response.put("errorCode", deleteResult);
            result.success(response);
        } catch (Exception e) {
            result.error("EXCEPTION", "Delete exception: " + e.getMessage(), null);
        }
    }

    private void clearDatabase(MethodChannel.Result result) {
        if (!isInitialized) {
            result.error("NOT_INITIALIZED", "SDK not initialized", null);
            return;
        }
        try {
            int clearResult = Bione.clear();
            Map<String, Object> response = new HashMap<>();
            response.put("success", clearResult == Bione.RESULT_OK);
            response.put("errorCode", clearResult);
            result.success(response);
        } catch (Exception e) {
            result.error("EXCEPTION", "Clear DB exception: " + e.getMessage(), null);
        }
    }

    private void getFreeId(MethodChannel.Result result) {
        if (!isInitialized) {
            result.error("NOT_INITIALIZED", "SDK not initialized", null);
            return;
        }
        try {
            int freeId = Bione.getFreeID();
            if (freeId >= 0) {
                result.success(freeId);
            } else {
                result.error("NO_FREE_ID", "No free ID: " + freeId, null);
            }
        } catch (Exception e) {
            result.error("EXCEPTION", "Get free ID exception: " + e.getMessage(), null);
        }
    }

    private byte[] captureFingerprint() {
        try {
            fingerprintScanner.prepare();
            Result captureResult = fingerprintScanner.capture();
            if (captureResult.error != FingerprintScanner.RESULT_OK) {
                fingerprintScanner.finish();
                return null;
            }

            FingerprintImage fpImage = (FingerprintImage) captureResult.data;
            int quality = Bione.getFingerprintQuality(fpImage);
            if (quality < 80) {
                fingerprintScanner.finish();
                return null;
            }

            Result featureResult = Bione.extractFeature(fpImage);
            fingerprintScanner.finish();
            if (featureResult.error == Bione.RESULT_OK) {
                return (byte[]) featureResult.data;
            }

        } catch (Exception e) {
            fingerprintScanner.finish();
        }
        return null;
    }

    private void getSdkVersion(MethodChannel.Result result) {
        try {
            String version = Terminal.getSdkVersion();
            result.success(version);
        } catch (Exception e) {
            result.error("EXCEPTION", "Failed to get SDK version: " + e.getMessage(), null);
        }
    }

    private void cleanup(MethodChannel.Result result) {
        try {
            if (fingerprintScanner != null) {
                fingerprintScanner.close();
                fingerprintScanner.powerOff();
            }
            if (isInitialized) {
                Bione.exit();
                isInitialized = false;
            }
            if (result != null) {
                result.success("Cleanup completed");
            }
        } catch (Exception e) {
            if (result != null) {
                result.error("CLEANUP_ERROR", "Cleanup failed: " + e.getMessage(), null);
            }
        }
    }

    @Override
    public void onDetachedFromEngine(FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
        cleanup(null);
    }

    /** Run blocking calls on background thread to avoid blocking Flutter UI */
    private void runAsync(Runnable task) {
        new Thread(task).start();
    }
}
