package ph.maynbyte.lutongbahay;

import android.app.Activity;
import android.content.Intent;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.net.Uri;
import android.view.WindowManager;
import java.io.*;
import java.util.concurrent.Executors;
import java.util.concurrent.ExecutorService;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

/** Android-only I/O. User data never leaves app storage unless a document is exported. */
public class MainActivity extends FlutterActivity {
    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    private MethodChannel.Result pending;
    private byte[] export;
    private static final int PHOTO=121, SAVE=122, READ=123;
    private static final int LIMIT=48*1024*1024;

    private interface Task { Object perform() throws Exception; }
    private void async(MethodChannel.Result reply, Task task) {
        worker.execute(() -> {
            try {
                Object value=task.perform();
                runOnUiThread(() -> reply.success(value));
            } catch (Exception e) {
                runOnUiThread(() -> reply.error("local",e.getMessage(),null));
            }
        });
    }
    private String storage(String value) throws Exception {
        File file=getDatabasePath("cookbook.db");
        file.getParentFile().mkdirs();
        try (SQLiteDatabase db=SQLiteDatabase.openOrCreateDatabase(file,null)) {
            db.execSQL("CREATE TABLE IF NOT EXISTS library (id INTEGER PRIMARY KEY, data TEXT NOT NULL)");
            if(value!=null) {
                if(value.getBytes("UTF-8").length>LIMIT) throw new IOException("Collection exceeds 48 MB. Use smaller photos.");
                db.beginTransaction();
                try {
                    db.execSQL("DELETE FROM library");
                    // Keep cursor rows small even for a large collection with pictures.
                    for(int i=0;i<value.length();) {
                        int end=Math.min(i+100000,value.length());
                        if(Character.isHighSurrogate(value.charAt(end-1)))end--;
                        db.execSQL("INSERT INTO library(data) VALUES (?)",new Object[]{value.substring(i,end)});
                        i=end;
                    }
                    db.setTransactionSuccessful();
                } finally {db.endTransaction();}
                return null;
            }
            StringBuilder out=new StringBuilder();
            try(Cursor c=db.rawQuery("SELECT data FROM library ORDER BY id", null)) {
                while(c.moveToNext()) out.append(c.getString(0));
            }
            return out.length()==0?null:out.toString();
        }
    }
    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),"lutong/local").setMethodCallHandler((call,result)->{
            switch(call.method) {
                case "load": async(result,()->storage(null)); return;
                case "store": async(result,()->storage((String)call.arguments)); return;
                case "awake":
                    if(Boolean.TRUE.equals(call.arguments))getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                    else getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                    result.success(null); return;
                case "photo": case "export": case "import":
                    if(pending!=null){result.error("busy","Finish the open file first.",null);return;}
                    boolean save=call.method.equals("export"), pic=call.method.equals("photo");
                    Intent pick=new Intent(save?Intent.ACTION_CREATE_DOCUMENT:Intent.ACTION_OPEN_DOCUMENT);
                    pick.addCategory(Intent.CATEGORY_OPENABLE);
                    pick.setType(pic?"image/*":save?"application/json":"*/*");
                    if(save){
                        pick.putExtra(Intent.EXTRA_TITLE,"lutong-bahay.json");
                        export=((String)call.arguments).getBytes(java.nio.charset.StandardCharsets.UTF_8);
                    }
                    pending=result;
                    try {startActivityForResult(pick,save?SAVE:pic?PHOTO:READ);}
                    catch(Exception e){pending=null;export=null;result.error("picker","No file picker available.",null);}
                    return;
                default: result.notImplemented();
            }
        });
    }
    @Override protected void onActivityResult(int request,int code,Intent data) {
        super.onActivityResult(request,code,data);
        if(request<PHOTO||request>READ||pending==null)return;
        MethodChannel.Result reply=pending; pending=null;
        byte[] backup=export; export=null;
        if(code!=Activity.RESULT_OK||data==null||data.getData()==null){reply.success(null);return;}
        Uri uri=data.getData();
        async(reply,()->{
            if(request==SAVE){
                try(OutputStream out=getContentResolver().openOutputStream(uri,"wt")){out.write(backup);}
                return true;
            }
            if(request==PHOTO){
                BitmapFactory.Options options=new BitmapFactory.Options();
                options.inJustDecodeBounds=true;
                try(InputStream in=getContentResolver().openInputStream(uri)){BitmapFactory.decodeStream(in,null,options);}
                options.inJustDecodeBounds=false;
                options.inSampleSize=1;
                while(Math.max(options.outWidth,options.outHeight)/options.inSampleSize>1080)options.inSampleSize*=2;
                try(InputStream in=getContentResolver().openInputStream(uri)){
                    Bitmap b=BitmapFactory.decodeStream(in,null,options);
                    if(b==null)throw new IOException("Choose a readable photo.");
                    ByteArrayOutputStream out=new ByteArrayOutputStream();
                    b.compress(Bitmap.CompressFormat.JPEG,85,out);b.recycle();
                    return android.util.Base64.encodeToString(out.toByteArray(),android.util.Base64.NO_WRAP);
                }
            }
            try(InputStream in=getContentResolver().openInputStream(uri)){
                ByteArrayOutputStream out=new ByteArrayOutputStream();
                byte[] chunk=new byte[16384]; int count;
                while((count=in.read(chunk))!=-1){
                    if(out.size()+count>LIMIT)throw new IOException("Backup exceeds 48 MB.");
                    out.write(chunk,0,count);
                }
                return out.toString("UTF-8");
            }
        });
    }
    @Override protected void onDestroy(){worker.shutdown();super.onDestroy();}
}
