package iq.school.khattati.plan;

import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.database.sqlite.SQLiteOpenHelper;

import org.json.JSONException;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;

/** Private on-device storage. The old preferences and localStorage are left
 * untouched for rollback. Writes replace a complete snapshot transactionally. */
final class PlanDatabase extends SQLiteOpenHelper {
    static final String FLUTTER = "settings";
    static final String LINKED = "linked_plans";
    private static final int CHUNK = 128 * 1024;
    private static PlanDatabase instance;

    static synchronized PlanDatabase get(Context context) {
        if (instance == null) instance = new PlanDatabase(context.getApplicationContext());
        return instance;
    }

    private PlanDatabase(Context context) {
        super(context, "khattati.db", null, 1);
    }

    @Override public void onCreate(SQLiteDatabase db) {
        db.execSQL("CREATE TABLE snapshots (scope TEXT NOT NULL, part INTEGER NOT NULL, "
            + "payload BLOB NOT NULL, PRIMARY KEY(scope,part))");
    }

    @Override public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {
        throw new IllegalStateException("Unsupported database version");
    }

    synchronized String read(String scope, String legacy) {
        ByteArrayOutputStream data = new ByteArrayOutputStream();
        try (Cursor rows = getReadableDatabase().rawQuery(
                "SELECT part,payload FROM snapshots WHERE scope=? ORDER BY part", new String[]{scope})) {
            int part = 0;
            while (rows.moveToNext()) {
                if (rows.getInt(0) != part++) throw new IllegalStateException("Missing snapshot data");
                byte[] chunk = rows.getBlob(1);
                data.write(chunk, 0, chunk.length);
            }
        }
        if (data.size() != 0) return new String(data.toByteArray(), StandardCharsets.UTF_8);
        if (legacy != null && !legacy.isEmpty()) write(scope, legacy);
        return legacy;
    }

    synchronized void write(String scope, String value) {
        try {
            JSONObject state = new JSONObject(value);
            if (LINKED.equals(scope)) state.getJSONObject("plans");
        } catch (JSONException ex) {
            throw new IllegalArgumentException("Invalid settings", ex);
        }
        byte[] bytes = value.getBytes(StandardCharsets.UTF_8);
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        try {
            db.delete("snapshots", "scope=?", new String[]{scope});
            // Keep each row well below Android's CursorWindow limit.
            for (int offset = 0; offset < bytes.length; offset += CHUNK) {
                ContentValues row = new ContentValues();
                row.put("scope", scope);
                row.put("part", offset / CHUNK);
                row.put("payload", Arrays.copyOfRange(bytes, offset, Math.min(bytes.length, offset+CHUNK)));
                db.insertOrThrow("snapshots", null, row);
            }
            db.setTransactionSuccessful();
        } finally {
            db.endTransaction();
        }
    }
}
