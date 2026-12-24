package iq.school.khattati.plan;
import android.content.Context;
import android.graphics.*;
import android.util.LruCache;
import org.json.*;
import java.io.*;
import java.util.HashMap;

/** Executes Rust's density-independent display list for the screen and for A4. */
final class Draw {
    private final Context app;
    final Typeface regular,bold;
    private final LruCache<String,Bitmap> images=new LruCache<String,Bitmap>(28*1024*1024){
        @Override protected int sizeOf(String k,Bitmap b){return b.getAllocationByteCount();}
    };
    private final LruCache<String,Bitmap> sheets=new LruCache<>(3);
    Bitmap preview(JSONArray commands){
        String key=commands.toString();
        Bitmap page=sheets.get(key);
        if(page==null){
            page=Bitmap.createBitmap(1190,1684,Bitmap.Config.ARGB_8888);
            Canvas paper=new Canvas(page);
            paper.scale(2,2);
            paint(paper,commands);
            sheets.put(key,page);
        }
        return page;
    }
    private final HashMap<String,Integer> colors=new HashMap<>();
    private final Paint p=new Paint(Paint.ANTI_ALIAS_FLAG|Paint.SUBPIXEL_TEXT_FLAG|Paint.FILTER_BITMAP_FLAG);
    Draw(Context ctx){
        app=ctx.getApplicationContext();
        regular=Typeface.createFromAsset(app.getAssets(),"regular.ttf");
        bold=Typeface.createFromAsset(app.getAssets(),"bold.ttf");
    }
    int color(String key){
        Integer value=colors.get(key);
        if(value==null){value=Color.parseColor(key);colors.put(key,value);}
        return value;
    }
    Bitmap bitmap(String path){
        Bitmap b=images.get(path);
        if(b==null)try(InputStream in=app.getAssets().open(path)){
            b=BitmapFactory.decodeStream(in);
            if(b!=null)images.put(path,b);
        }catch(IOException e){throw new IllegalStateException(path,e);}
        return b;
    }
    void paint(Canvas canvas,JSONArray commands){

        for(int j=0;j<commands.length();j++){
            JSONArray a=commands.optJSONArray(j);
            String k=a.optString(0);
            int x=a.optInt(1),y=a.optInt(2),w=a.optInt(3),h=a.optInt(4);
            if(w<1||k.equals("coursePreview"))continue;
            if(k.equals("p")){
                Bitmap page=preview(a.optJSONArray(4));
                p.setColorFilter(null);p.setColor(Color.WHITE);
                canvas.drawBitmap(page,null,new RectF(x,y,x+w,y+w*842f/595f),p);
                continue;
            }
            boolean isText=k.equals("t");

            p.setStyle(Paint.Style.FILL);p.setColorFilter(null);
            if(isText){
                String value=a.optString(4);if(value.length()==0)continue;
                p.setTypeface(a.optBoolean(6)?bold:regular);p.setColor(color(a.optString(7)));
                p.setTextSize((float)a.optDouble(5));p.setTextScaleX(1f);
                float width=p.measureText(value);
                if(width>w)p.setTextScaleX(w/width);
                boolean right=a.optBoolean(8);
                p.setTextAlign(right?Paint.Align.RIGHT:Paint.Align.CENTER);
                canvas.drawText(value,right?x+w:x+w*.5f,y-(p.ascent()+p.descent())*.5f,p);
                continue;
            }
            RectF rect=new RectF(x,y,x+w,y+h);
            if(k.equals("b")){
                float radius=a.optInt(5);
                p.setColor(color(a.optString(6)));
                canvas.drawRoundRect(rect,radius,radius,p);
                if(!a.optString(7).isEmpty()){
                    p.setColor(color(a.optString(7)));p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(.8f);
                    rect.inset(.4f,.4f);canvas.drawRoundRect(rect,radius,radius,p);
                }
            }else{
                Bitmap im=bitmap(a.optString(5));if(im==null)continue;
                int radius=a.optInt(7);p.setColor(Color.WHITE);
                if(radius>0){
                    canvas.save();Path path=new Path();
                    if(a.optString(5).matches(".*-(art|grid).png"))
                        path.addRoundRect(rect,new float[]{radius,radius,radius,radius,0,0,0,0},Path.Direction.CW);
                    else path.addRoundRect(rect,radius,radius,Path.Direction.CW);
                    canvas.clipPath(path);
                }
                if(!a.optString(6).isEmpty())p.setColorFilter(new PorterDuffColorFilter(color(a.optString(6)),PorterDuff.Mode.SRC_IN));
                canvas.drawBitmap(im,null,rect,p);
                if(radius>0)canvas.restore();
            }
        }
    }
}
