package iq.school.khattati.plan;

import android.app.Dialog;
import android.content.Context;
import android.content.res.ColorStateList;
import android.graphics.*;
import android.graphics.drawable.*;
import android.os.Build;
import android.text.*;
import android.util.TypedValue;
import android.view.*;
import android.view.inputmethod.*;
import android.widget.*;
import org.json.*;

import static android.view.ViewGroup.LayoutParams.MATCH_PARENT;
import static android.view.ViewGroup.LayoutParams.WRAP_CONTENT;

/** Android touch, IME and progress surfaces share Rust's current palette and type scale. */
final class IndigoDialogs {
    private final MainActivity host;
    private final Draw draw;
    private final int card,ink,accent,base,soft,muted,line,bg;
    private final float fontScale;
    private final Dialog dialog;
    private final LinearLayout sheet;
    private final boolean full;

    IndigoDialogs(MainActivity activity,Draw painter,JSONObject palette,boolean fullscreen) {
        host=activity;
        draw=painter;
        card=color(palette,"card"); ink=color(palette,"ink"); accent=color(palette,"accent");
        base=color(palette,"base"); soft=color(palette,"soft"); muted=color(palette,"muted");
        line=color(palette,"line"); bg=color(palette,"bg");
        fontScale=(float)palette.optDouble("factor",1);
        full=fullscreen;
        dialog=new Dialog(host,android.R.style.Theme_Material_Light_NoActionBar);
        Window win=dialog.getWindow();
        win.setBackgroundDrawable(new ColorDrawable(Color.TRANSPARENT));
        win.setGravity(Gravity.BOTTOM|Gravity.CENTER_HORIZONTAL);
        win.addFlags(WindowManager.LayoutParams.FLAG_DIM_BEHIND);
        win.setDimAmount(.48f);
        win.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
        win.setStatusBarColor(0xff202946);
        win.setNavigationBarColor(0xff202946);
        sheet=box(LinearLayout.VERTICAL);
        sheet.setFitsSystemWindows(true);
        if(full){
            sheet.setBackgroundColor(card);
            dialog.setContentView(sheet);
        }else{
            ScrollView scroll=new ScrollView(host);
            scroll.setVerticalScrollBarEnabled(false);
            scroll.setFillViewport(false);
            scroll.setFitsSystemWindows(true);
            scroll.addView(sheet,new ScrollView.LayoutParams(MATCH_PARENT,WRAP_CONTENT));
            sheet.setPadding(dp(16),0,dp(16),dp(18));
            sheet.setBackground(shape(card,22));
            dialog.setContentView(scroll);
            View handle=new View(host);
            handle.setBackground(shape(line,3));
            LinearLayout.LayoutParams lp=params(42,4);
            lp.gravity=Gravity.CENTER_HORIZONTAL;lp.topMargin=dp(8);
            sheet.addView(handle,lp);
            gap(sheet,6);
        }
    }
    private int color(JSONObject palette,String key){return draw.color(palette.optString(key));}
    private int dp(int v){return v<=0?v:Math.round(v*host.getResources().getDisplayMetrics().density);}
    private LinearLayout.LayoutParams params(int w,int h){return new LinearLayout.LayoutParams(dp(w),dp(h));}
    private LinearLayout.LayoutParams flex(int h){return new LinearLayout.LayoutParams(0,dp(h),1);}
    private LinearLayout box(int orientation){
        LinearLayout l=new LinearLayout(host);
        l.setOrientation(orientation);l.setGravity(Gravity.CENTER_VERTICAL);
        l.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        return l;
    }
    private GradientDrawable shape(int color,int radius){
        GradientDrawable d=new GradientDrawable();
        d.setColor(color);d.setCornerRadius(dp(radius));
        return d;
    }
    private void gap(LinearLayout l,int size){l.addView(new Space(host),params(size,size));}
    private void style(TextView t,int size,int color,boolean bold) {
        t.setTextDirection(View.TEXT_DIRECTION_FIRST_STRONG_RTL);
        t.setTextSize(TypedValue.COMPLEX_UNIT_DIP,size*fontScale);
        t.setTextColor(color);
        t.setTypeface(bold?draw.bold:draw.regular);
    }
    private TextView label(String name,int size,int color,boolean bold){
        TextView t=new TextView(host);style(t,size,color,bold);
        t.setText(name);t.setGravity(Gravity.CENTER);return t;
    }
    private ImageView glyph(String name,int color,int padding){
        ImageView v=new ImageView(host);
        v.setImageBitmap(draw.bitmap("i/"+name+".png"));
        v.setColorFilter(color,PorterDuff.Mode.SRC_IN);
        int p=dp(padding);v.setPadding(p,p,p,p);
        return v;
    }
    private void action(View v,String name,int fill,View.OnClickListener fn){
        v.setContentDescription(name);
        v.setFocusable(true);
        v.setBackground(new RippleDrawable(ColorStateList.valueOf(0x408aa0ef),shape(fill,15),null));
        v.setOnClickListener(fn);
    }
    private TextView button(String name,boolean primary,View.OnClickListener fn){
        TextView v=label(name,14,primary?Color.WHITE:accent,true);
        action(v,name,primary?base:soft,fn);
        return v;
    }
    private void header(String title,String icon){
        LinearLayout h=box(LinearLayout.HORIZONTAL);
        if(full)h.setPadding(dp(12),0,dp(12),0);
        ImageView mark=glyph(icon,accent,9);mark.setBackground(shape(soft,13));
        h.addView(mark,params(40,40));
        gap(h,11);
        TextView heading=label(title,16,ink,true);
        heading.setGravity(Gravity.RIGHT|Gravity.CENTER_VERTICAL);
        h.addView(heading,flex(48));
        ImageView close=glyph("x",muted,13);
        action(close,"إغلاق",bg,v->dialog.cancel());
        h.addView(close,params(44,44));
        sheet.addView(h,params(MATCH_PARENT,full?64:54));
        if(!full)gap(sheet,13);
    }
    private void show(){
        dialog.show();
        dialog.getWindow().setLayout(full?MATCH_PARENT:Math.min(host.getResources().getDisplayMetrics().widthPixels,dp(580)),full?MATCH_PARENT:WRAP_CONTENT);
    }
    private static String ar(int n){
        StringBuilder s=new StringBuilder();
        for(char d:String.valueOf(n).toCharArray())s.append((char)(d-'0'+'٠'));
        return s.toString();
    }
    void zoom(Bitmap paper,String title){
        header(title,"expand");
        TextView percentage=label("١٠٠٪",14,accent,true);
        PaperView view=new PaperView(host,paper,n->percentage.setText(ar(n)+"٪"));
        view.setBackgroundColor(bg);
        sheet.addView(view,new LinearLayout.LayoutParams(MATCH_PARENT,0,1));
        LinearLayout bar=box(LinearLayout.HORIZONTAL);
        bar.setGravity(Gravity.CENTER);
        ImageView plus=glyph("plus",Color.WHITE,13),minus=glyph("minus",accent,13);
        action(plus,"تكبير الورقة",base,v->view.change(1.5f));
        action(minus,"تصغير الورقة",soft,v->view.change(1/1.5f));
        action(percentage,"ملاءمة الورقة",soft,v->view.reset());
        bar.addView(plus,params(48,48));gap(bar,8);
        bar.addView(percentage,params(84,48));gap(bar,8);
        bar.addView(minus,params(48,48));gap(bar,14);
        bar.addView(button("تمّ",true,v->dialog.dismiss()),params(80,48));
        sheet.addView(bar,params(MATCH_PARENT,76));
        show();
    }
    void edit(JSONArray e) {
        String key=e.optString(1),value=e.optString(2);
        boolean multi=e.optBoolean(4),search=key.equals("query");
        int limit=Math.max(value.length(),multi?3000:100);
        String title=e.optString(3);
        header(title,search?"search":"pen");
        EditText field=new EditText(host);
        field.setInputType(InputType.TYPE_CLASS_TEXT|(multi?InputType.TYPE_TEXT_FLAG_MULTI_LINE:0));
        field.setSingleLine(!multi);
        field.setMinLines(multi?3:1);
        field.setMaxLines(multi?6:1);
        style(field,15,ink,false);
        field.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        field.setTextDirection(View.TEXT_DIRECTION_RTL);
        field.setGravity(Gravity.RIGHT|(multi?Gravity.TOP:Gravity.CENTER_VERTICAL));
        field.setLineSpacing(dp(3),1.14f);
        field.setPadding(dp(14),dp(12),dp(14),dp(12));
        field.setHint(title);
        field.setHintTextColor(muted);
        field.setHighlightColor((accent&0xffffff)|0x45000000);
        if(Build.VERSION.SDK_INT>=29){
            GradientDrawable cursor=shape(accent,1);
            cursor.setSize(dp(2),dp(22));field.setTextCursorDrawable(cursor);
        }
        GradientDrawable border=shape(bg,15);border.setStroke(dp(1),accent);
        field.setBackground(border);
        field.setFilters(new InputFilter[]{new InputFilter.LengthFilter(limit)});
        field.setText(value);
        field.setSelection(field.length());
        sheet.addView(field,params(MATCH_PARENT,WRAP_CONTENT));
        if(multi){
            TextView count=label(ar(field.length())+" من "+ar(limit),11,muted,false);
            count.setGravity(Gravity.LEFT|Gravity.CENTER_VERTICAL);
            sheet.addView(count,params(MATCH_PARENT,28));
            field.addTextChangedListener(new TextWatcher(){
                public void beforeTextChanged(CharSequence s,int a,int b,int c){}
                public void onTextChanged(CharSequence s,int a,int b,int c){}
                public void afterTextChanged(Editable value){count.setText(ar(value.length())+" من "+ar(limit));}
            });
        }else gap(sheet,14);
        LinearLayout controls=box(LinearLayout.HORIZONTAL);
        TextView ok=button(search?"بحث":"حفظ",true,v->{
            dialog.dismiss();
            host.act(key,field.getText().toString());
        });
        controls.addView(ok,flex(48));gap(controls,10);
        controls.addView(button("إلغاء",false,v->dialog.cancel()),flex(48));
        sheet.addView(controls,params(MATCH_PARENT,52));
        if(!multi){
            field.setImeOptions(search?EditorInfo.IME_ACTION_SEARCH:EditorInfo.IME_ACTION_DONE);
            field.setOnEditorActionListener((v,id,event)->{
                if(id!=EditorInfo.IME_ACTION_SEARCH&&id!=EditorInfo.IME_ACTION_DONE)return false;
                return ok.performClick();
            });
        }
        field.requestFocus();
        dialog.getWindow().setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_VISIBLE|WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
        show();
        field.post(()->((InputMethodManager)host.getSystemService(Context.INPUT_METHOD_SERVICE)).showSoftInput(field,InputMethodManager.SHOW_IMPLICIT));
    }
    final class Progress {
        private final int max;
        private final TextView count,percent;
        private final LinearLayout.LayoutParams fill;
        private final View meter;
        Progress(int topics,boolean print,Runnable cancel) {
            max=Math.max(1,topics);
            dialog.setCanceledOnTouchOutside(false);
            dialog.setOnCancelListener(d->cancel.run());
            header(topics>0?"تجهيز خطة الصف":"تجهيز الخطة",print?"print":"download");
            LinearLayout status=box(LinearLayout.HORIZONTAL);
            count=label("",13,ink,false);
            count.setGravity(Gravity.RIGHT|Gravity.CENTER_VERTICAL);
            status.addView(count,flex(46));
            percent=label("",16,accent,true);
            percent.setBackground(shape(soft,12));
            status.addView(percent,params(72,38));
            sheet.addView(status,params(MATCH_PARENT,48));
            gap(sheet,8);
            LinearLayout track=box(LinearLayout.HORIZONTAL);
            track.setBackground(shape(soft,6));track.setWeightSum(max);
            meter=new View(host);meter.setBackground(shape(base,6));
            fill=params(0,10);
            track.addView(meter,fill);
            sheet.addView(track,params(MATCH_PARENT,10));
            gap(sheet,22);
            sheet.addView(button("إلغاء",false,v->dialog.cancel()),params(MATCH_PARENT,48));
            setProgress(0);
            show();
        }
        void setProgress(int n){
            fill.weight=n;meter.requestLayout();
            percent.setText(ar(100*n/max)+"٪");
            count.setText(n==max?"التحقق من ملف PDF":max==1?"تجهيز صفحات الورقة":ar(n)+" من "+ar(max)+" موضوعًا");
        }
        void dismiss(){if(dialog.isShowing())dialog.dismiss();}
    }
}
