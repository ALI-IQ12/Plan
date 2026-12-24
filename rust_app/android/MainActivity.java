package iq.school.khattati.plan;
import android.app.*;
import android.os.*;
import android.content.*;
import android.content.res.Configuration;
import android.graphics.*;
import android.graphics.drawable.GradientDrawable;
import android.view.*;
import android.view.inputmethod.InputMethodManager;
import android.widget.*;
import android.print.*;
import android.net.Uri;
import org.json.*;
import java.io.*;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Locale;
import java.util.concurrent.*;

public final class MainActivity extends Activity {
    static {System.loadLibrary("khattati");}
    private static native void start(String data,String day,boolean dark);
    private static native String dispatch(String action,String value);
    private static native String sheets(int topic,int mode);
    private static native boolean pdf(String path,int count);
    private static final ExecutorService WORK=Executors.newSingleThreadExecutor();
    private static final String SCOPE="rust.indigo.31";
    private PlanDatabase storage;
    private Draw draw;
    private FrameLayout root,shade;
    private ScrollView body,panel;
    private String open="";
    private float scale;
    private JSONObject last;
    private File pending;
    private boolean ready;
    private volatile boolean cancel;
    private float downX,downY;
    private String today;
    private boolean night(){return (getResources().getConfiguration().uiMode&Configuration.UI_MODE_NIGHT_MASK)==Configuration.UI_MODE_NIGHT_YES;}
    private String date(){return LocalDate.now(ZoneId.of("Asia/Baghdad")).toString();}
    @Override public void onCreate(Bundle state){
        super.onCreate(state);
        storage=PlanDatabase.get(this);
        draw=new Draw(this);
        root=new FrameLayout(this);root.setLayoutDirection(View.LAYOUT_DIRECTION_LTR);root.setBackgroundColor(0xff252e55);
        body=scroll();shade=new FrameLayout(this);shade.setBackgroundColor(0x81091834);shade.setVisibility(View.GONE);
        panel=scroll();shade.setOnClickListener(v->act("close"));
        root.addView(body);root.addView(shade);shade.addView(panel);
        setContentView(root);
        root.addOnLayoutChangeListener((v,a,b,c,d,e,f,g,h)->{
            if(c-a<=0)return;
            float next=Math.min(c-a,Math.round(getResources().getDisplayMetrics().density*580))/390f;
            if(next!=scale||d-b!=h-f){scale=next;if(ready)root.post(()->display(last,false));}
        });
        today=date();
        WORK.execute(()->{
            try{
                String old=storage.read(SCOPE,null);
                if(old==null)old=storage.read(PlanDatabase.LINKED,null);
                start(old==null?"{}":old,today,night());
                runOnUiThread(()->{ready=true;act("");});
            }catch(Exception e){runOnUiThread(()->message("تعذّر فتح بيانات الخطط المحفوظة."));}
        });
    }
    @Override protected void onResume(){
        super.onResume();
        if(ready&&!date().equals(today)){today=date();act("todayChanged",today);}
    }
    ScrollView scroll(){ScrollView s=new ScrollView(this);s.setVerticalScrollBarEnabled(false);s.setOverScrollMode(View.OVER_SCROLL_IF_CONTENT_SCROLLS);return s;}
    @Override public boolean dispatchTouchEvent(MotionEvent e){
        if(e.getAction()==MotionEvent.ACTION_DOWN){downX=e.getX();downY=e.getY();}
        if(e.getAction()==MotionEvent.ACTION_UP&&ready&&scale>0&&open.isEmpty()){
            float dx=(e.getX()-downX)/scale,dy=(e.getY()-downY)/scale;
            if(Math.abs(dx)>65&&Math.abs(dx)>2.5*Math.abs(dy)){
                int[] pos=new int[2];body.getLocationInWindow(pos);
                float y=(downY-pos[1]+body.getScrollY())/scale;
                JSONArray hits=last.optJSONObject("body").optJSONArray("hits");
                for(int j=0;j<hits.length();j++){
                    JSONArray h=hits.optJSONArray(j);String a=h.optString(4);
                    if((a.equals("magnify")&&y>=h.optInt(1)&&y<=h.optInt(1)+h.optInt(3))||(a.equals("pick")&&y>=h.optInt(1)-137&&y<=h.optInt(1)+42)){
                        e.setAction(MotionEvent.ACTION_CANCEL);super.dispatchTouchEvent(e);
                        act(a.equals("pick")?(dx>0?"next":"prev"):(dx>0?"leaf+":"leaf-"));return true;
                    }
                }
            }
        }
        return super.dispatchTouchEvent(e);
    }
    void message(String text){Toast.makeText(this,text,Toast.LENGTH_SHORT).show();}
    @Override public void onBackPressed(){if(ready)act("back");else super.onBackPressed();}
    void act(String action){act(action,"");}
    void act(String action,String arg){
        if(!ready||isFinishing()||isDestroyed())return;
        try{
            last=new JSONObject(dispatch(action,arg));
            if(last.has("save")){
                String data=last.getString("save");last.remove("save");
                WORK.execute(()->{try{storage.write(SCOPE,data);}catch(Exception e){runOnUiThread(()->message("تعذّر حفظ التغييرات"));}});
            }
            if(scale==0&&root.getWidth()>0)scale=root.getWidth()/390f;
            if(scale>0)display(last,true);
            String notice=last.optString("notice");if(!notice.isEmpty())message(notice);
            JSONArray e=last.optJSONArray("effect");if(e!=null)effect(e);
        }catch(JSONException e){throw new IllegalStateException(e);}
    }
    int px(int n){return Math.round(n*scale);}
    final class Surface extends FrameLayout{
        final JSONArray commands;
        final float density;
        Surface(JSONObject scene){
            super(MainActivity.this);density=scale;commands=scene.optJSONArray("ops");
            setWillNotDraw(false);setBackgroundColor(draw.color(scene.optString("bg")));setClickable(true);
            for(int j=0;j<commands.length();j++){
                JSONArray op=commands.optJSONArray(j);
                if(!op.optString(0).equals("coursePreview"))continue;
                ScrollView window=scroll();
                LinearLayout column=new LinearLayout(MainActivity.this);
                column.setOrientation(LinearLayout.VERTICAL);
                window.addView(column);
                window.setOnTouchListener((v,event)->{
                    if(event.getActionMasked()==MotionEvent.ACTION_DOWN)v.getParent().requestDisallowInterceptTouchEvent(true);
                    return false;
                });
                JSONArray pages=op.optJSONArray(5);
                int width=px(op.optInt(3));
                for(int i=0;i<pages.length();i++){
                    ImageView sheet=new ImageView(MainActivity.this);
                    sheet.setImageBitmap(draw.preview(pages.optJSONArray(i)));
                    sheet.setScaleType(ImageView.ScaleType.FIT_XY);
                    sheet.setContentDescription("معاينة الورقة "+(i+1));
                    sheet.setOnClickListener(v->act("zoom"));
                    column.addView(sheet,new LinearLayout.LayoutParams(width,Math.round(width*842f/595f)));
                }
                LayoutParams lp=new LayoutParams(width,px(op.optInt(4)),Gravity.LEFT|Gravity.TOP);
                lp.leftMargin=px(op.optInt(1));lp.topMargin=px(op.optInt(2));
                addView(window,lp);
            }
            JSONArray hits=scene.optJSONArray("hits");
            for(int i=0;i<hits.length();i++){
                JSONArray h=hits.optJSONArray(i);String a=h.optString(4);View button=new View(MainActivity.this);
                button.setContentDescription(h.optString(5).isEmpty()?a:h.optString(5));button.setFocusable(true);
                button.setOnClickListener(v->act(a));button.setBackground(new android.graphics.drawable.RippleDrawable(android.content.res.ColorStateList.valueOf(0x338ba3ff),null,new android.graphics.drawable.ColorDrawable(0xffffffff)));
                LayoutParams lp=new LayoutParams(px(h.optInt(2)),px(h.optInt(3)),Gravity.LEFT|Gravity.TOP);
                lp.leftMargin=px(h.optInt(0));lp.topMargin=px(h.optInt(1));addView(button,lp);
            }
        }
        @Override protected void onDraw(Canvas c){c.save();c.scale(density,density);draw.paint(c,commands);c.restore();}
    }
    void place(ScrollView v,JSONObject scene,boolean reset){
        int position=reset?0:v.getScrollY();v.removeAllViews();
        int h=px(scene.optInt("h"));boolean modal=v==panel;
        int height=modal?Math.min(h,Math.max(1,root.getHeight()-px(22))):FrameLayout.LayoutParams.MATCH_PARENT;
        v.setLayoutParams(new FrameLayout.LayoutParams(px(390),height,Gravity.CENTER_HORIZONTAL|Gravity.BOTTOM));
        if(modal){
            GradientDrawable mask=new GradientDrawable();mask.setColor(draw.color(scene.optString("bg")));mask.setCornerRadius(px(22));v.setBackground(mask);v.setClipToOutline(true);
        }else v.setBackgroundColor(draw.color(scene.optString("bg")));
        v.addView(new Surface(scene),new FrameLayout.LayoutParams(px(390),h));
        v.post(()->{v.scrollTo(0,position);if(v.getChildCount()>0)v.getChildAt(0).invalidate();});
    }
    void display(JSONObject out,boolean fresh){
        if(out==null||isDestroyed()||scale<=0)return;
        String key=out.optString("key");
        place(body,out.optJSONObject("body"),fresh&&out.optBoolean("reset"));
        boolean modal=!key.isEmpty();
        body.setImportantForAccessibility(modal?View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS:View.IMPORTANT_FOR_ACCESSIBILITY_AUTO);
        shade.setVisibility(modal?View.VISIBLE:View.GONE);
        if(modal){
            if(!open.equals(key)){
                shade.removeView(panel);panel=scroll();shade.addView(panel);
            }
            place(panel,out.optJSONObject("sheet"),!open.equals(key));
        }
        open=key;
    }
    void effect(JSONArray e){
        String a=e.optString(0),key=e.optString(1),value=e.optString(2);
        if(a.equals("exit")){finish();return;}
        if(a.equals("pdf")){export(e);return;}
        if(a.equals("zoom")){
            JSONArray ops=last.optJSONObject("sheet").optJSONArray("ops");
            for(int j=0;j<ops.length();j++){JSONArray op=ops.optJSONArray(j);if(op.optString(0).equals("coursePreview")){zoom(op.optJSONArray(5).optJSONArray(0));break;}if(op.optString(0).equals("p")){zoom(op.optJSONArray(4));break;}}
            return;
        }
        if(a.equals("date")){
            LocalDate day;try{day=LocalDate.parse(value);}catch(Exception ignored){day=LocalDate.parse(today);}
            DatePickerDialog picker=new DatePickerDialog(this,(view,y,m,d)->act(key,LocalDate.of(y,m+1,d).toString()),day.getYear(),day.getMonthValue()-1,day.getDayOfMonth());
            if(e.optBoolean(3))picker.setButton(DialogInterface.BUTTON_NEUTRAL,"مسح",(dlg,w)->act(key,""));
            picker.show();return;
        }
        AlertDialog.Builder b=new AlertDialog.Builder(this);
        if(a.equals("list")){
            JSONArray rows=e.optJSONArray(2);String[] items=new String[rows.length()];
            for(int i=0;i<items.length;i++)items[i]=rows.optString(i);
            b.setItems(items,(dlg,i)->act(key,items[i])).show();return;
        }
        EditText t=new EditText(this);t.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);t.setTextDirection(View.TEXT_DIRECTION_FIRST_STRONG_RTL);t.setGravity(Gravity.RIGHT);
        t.setTypeface(draw.regular);t.setTextSize(16);t.setSingleLine(!e.optBoolean(4));t.setMaxLines(e.optBoolean(4)?9:1);
        t.setFilters(new android.text.InputFilter[]{new android.text.InputFilter.LengthFilter(e.optBoolean(4)?3000:100)});
        t.setText(value);t.setSelection(t.length());t.setPadding(px(18),px(16),px(18),px(16));
        AlertDialog dlg=b.setTitle(e.optString(3)).setView(t).setPositiveButton(key.equals("query")?"بحث":"حفظ",(d,i)->act(key,t.getText().toString())).setNegativeButton("إلغاء",null).create();
        dlg.getWindow().setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_VISIBLE);
        dlg.getWindow().getDecorView().setLayoutDirection(View.LAYOUT_DIRECTION_RTL);dlg.show();t.requestFocus();
    }
    void zoom(JSONArray commands){
        ScrollView vertical=scroll();HorizontalScrollView horizontal=new HorizontalScrollView(this);
        int w=px(740);View view=new View(this){protected void onDraw(Canvas canvas){canvas.scale(w/595f,w/595f);draw.paint(canvas,commands);}};
        horizontal.addView(view,new FrameLayout.LayoutParams(w,Math.round(w*842f/595f)));vertical.addView(horizontal);
        new AlertDialog.Builder(this).setView(vertical).setPositiveButton("تمّ",null).show();horizontal.post(()->horizontal.fullScroll(View.FOCUS_RIGHT));
    }

    private void clean(File dir){
        if(dir==null)return;
        File[] list=dir.listFiles();
        if(list!=null)for(File file:list)file.delete();
        dir.delete();
    }
    private void export(JSONArray e){
        boolean print=e.optBoolean(1);int count=e.optInt(2),mode=e.optInt(3),leaf=e.optInt(4);
        String label=e.optString(5);
        ProgressDialog dlg=new ProgressDialog(this);dlg.setProgressStyle(ProgressDialog.STYLE_HORIZONTAL);
        dlg.setTitle(count>0?"تجهيز خطة الصف":"تجهيز الخطة");dlg.setMax(Math.max(count,1));
        cancel=false;dlg.setOnCancelListener(d->cancel=true);
        dlg.setButton(DialogInterface.BUTTON_NEGATIVE,"إلغاء",(d,i)->cancel=true);dlg.show();
        WORK.execute(()->{
            File dir=new File(getCacheDir(),"sheets-"+System.nanoTime());
            Bitmap b=null;
            try{
                if(!dir.mkdir())throw new IOException();
                Draw writer=new Draw(this);b=Bitmap.createBitmap(1190,1684,Bitmap.Config.ARGB_8888);
                int n=0;
                for(int index=0;index<Math.max(count,1);index++){
                    if(cancel||isDestroyed())throw new InterruptedException();
                    JSONArray pages=new JSONArray(sheets(count>0?index:-1,mode));
                    for(int j=0;j<pages.length();j++){
                        if(leaf>=0&&j!=Math.min(leaf,pages.length()-1))continue;
                        b.eraseColor(Color.WHITE);
                        Canvas canvas=new Canvas(b);canvas.scale(2,2);writer.paint(canvas,pages.getJSONArray(j));
                        try(FileOutputStream stream=new FileOutputStream(new File(dir,n+".jpg"))){
                            if(!b.compress(Bitmap.CompressFormat.JPEG,92,stream))throw new IOException();
                        }
                        n++;
                    }
                    int progress=index+1;runOnUiThread(()->dlg.setProgress(progress));
                }
                if(cancel||isDestroyed())throw new InterruptedException();
                if(n==0||!pdf(dir.getAbsolutePath(),n))throw new IOException();
                File file=new File(dir,"course.pdf");final int total=n;
                for(int j=0;j<n;j++)new File(dir,j+".jpg").delete();
                try(android.graphics.pdf.PdfRenderer reader=new android.graphics.pdf.PdfRenderer(ParcelFileDescriptor.open(file,ParcelFileDescriptor.MODE_READ_ONLY))){
                    if(reader.getPageCount()!=total||file.length()<total*1500L)throw new IOException();
                    for(int j:new int[]{0,total-1}){
                        try(android.graphics.pdf.PdfRenderer.Page page=reader.openPage(j)){
                            b.eraseColor(Color.WHITE);page.render(b,null,null,android.graphics.pdf.PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY);
                            int pixels=0;
                            for(int y=155;y<1550;y+=12)for(int x=30;x<1160;x+=12)
                                if(Color.green(b.getPixel(x,y))<212)pixels++;
                            if(pixels<4)throw new IOException("Empty sheet");
                        }
                    }
                }
                runOnUiThread(()->{
                    if(!isDestroyed())dlg.dismiss();
                    if(isFinishing()||isDestroyed()||cancel){clean(dir);return;}
                    try{
                        if(print){
                            PrintManager manager=(PrintManager)getSystemService(PRINT_SERVICE);
                            manager.print(label,new FilePrintAdapter(file,total,()->clean(dir)),new PrintAttributes.Builder()
                                .setMediaSize(PrintAttributes.MediaSize.ISO_A4).setMinMargins(PrintAttributes.Margins.NO_MARGINS).build());
                        }else{
                            pending=file;
                            startActivityForResult(new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                                .setType("application/pdf").putExtra(Intent.EXTRA_TITLE,label),42);
                        }
                    }catch(Exception ex){clean(dir);message("تعذّر فتح خدمة الطباعة أو التخزين.");}
                });
            }catch(Exception ex){
                clean(dir);
                runOnUiThread(()->{if(!isDestroyed()){dlg.dismiss();if(!cancel)message("تعذّر تجهيز الملف. لم تتغيّر الدروس أو المواعيد.");}});
            }finally{if(b!=null)b.recycle();}
        });
    }
    @Override protected void onActivityResult(int request,int result,Intent data){
        super.onActivityResult(request,result,data);
        if(request!=42||pending==null)return;
        File file=pending;pending=null;
        WORK.execute(()->{
            try{
                if(result!=RESULT_OK||data==null||data.getData()==null)return;
                try(InputStream in=new FileInputStream(file);OutputStream out=getContentResolver().openOutputStream(data.getData(),"wt")){
                    if(out==null)throw new IOException();
                    byte[] buf=new byte[65536];int n;
                    while((n=in.read(buf))!=-1)out.write(buf,0,n);
                    out.flush();
                }
                runOnUiThread(()->message("حُفظت الخطة بصيغة PDF"));
            }catch(IOException|RuntimeException error){runOnUiThread(()->message("تعذّر حفظ الملف. تحقّق من المساحة ووجهة الحفظ."));}
            finally{clean(file.getParentFile());}
        });
    }
}
