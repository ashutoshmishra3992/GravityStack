package com.appsnweb.gravitystack.firebase;

import android.app.Activity;
import android.os.Bundle;
import android.view.View;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import com.google.firebase.analytics.FirebaseAnalytics;
import java.util.Map;
import org.godotengine.godot.Dictionary;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

public class FirebaseAnalyticsPlugin extends GodotPlugin {

    private FirebaseAnalytics analytics;

    public FirebaseAnalyticsPlugin(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "FirebaseAnalytics";
    }

    @Nullable
    @Override
    public View onMainCreate(Activity activity) {
        if (activity != null) {
            analytics = FirebaseAnalytics.getInstance(activity);
        }
        return super.onMainCreate(activity);
    }

    @UsedByGodot
    public void logEvent(String eventName, Dictionary params) {
        if (analytics == null) {
            Activity act = getActivity();
            if (act == null) {
                return;
            }
            analytics = FirebaseAnalytics.getInstance(act);
        }
        Bundle bundle = new Bundle();
        if (params != null) {
            for (Map.Entry<String, Object> entry : params.entrySet()) {
                String key = entry.getKey();
                Object value = entry.getValue();
                if (value instanceof String) {
                    bundle.putString(key, (String) value);
                } else if (value instanceof Integer) {
                    bundle.putLong(key, ((Integer) value).longValue());
                } else if (value instanceof Long) {
                    bundle.putLong(key, (Long) value);
                } else if (value instanceof Float) {
                    bundle.putDouble(key, ((Float) value).doubleValue());
                } else if (value instanceof Double) {
                    bundle.putDouble(key, (Double) value);
                } else if (value instanceof Boolean) {
                    bundle.putString(key, value.toString());
                } else if (value != null) {
                    bundle.putString(key, value.toString());
                }
            }
        }
        analytics.logEvent(eventName, bundle);
    }
}
