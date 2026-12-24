package iq.school.khattati.plan;

import android.content.Context;
import android.graphics.*;
import android.view.*;
import java.util.function.IntConsumer;

/** Fits the same raster used by the A4 preview into a measured viewport. */
final class PaperView extends View {
    private final Bitmap sheet;
    private final Paint paint=new Paint(Paint.FILTER_BITMAP_FLAG | Paint.ANTI_ALIAS_FLAG);
    private final RectF bounds=new RectF();
    private final ScaleGestureDetector pinch;
    private final GestureDetector taps;
    private final IntConsumer report;
    private float fit,zoom=1,left,top,lastX,lastY;
    private boolean multiple;

    PaperView(Context context, Bitmap page, IntConsumer report) {
        super(context);
        sheet=page;
        this.report=report;
        setContentDescription("ورقة الخطة المكبّرة");
        setClickable(true);
        setFocusable(true);
        pinch=new ScaleGestureDetector(context,new ScaleGestureDetector.SimpleOnScaleGestureListener(){
            @Override public boolean onScale(ScaleGestureDetector detector){
                scaleTo(zoom*detector.getScaleFactor(),detector.getFocusX(),detector.getFocusY());
                return true;
            }
        });
        pinch.setQuickScaleEnabled(false);
        taps=new GestureDetector(context,new GestureDetector.SimpleOnGestureListener(){
            @Override public boolean onDown(MotionEvent e){return true;}
            @Override public boolean onDoubleTap(MotionEvent e){
                scaleTo(zoom>1.01f ? 1 : 2.5f,e.getX(),e.getY());
                return true;
            }
            @Override public boolean onSingleTapConfirmed(MotionEvent e){return performClick();}
        });
    }
    @Override protected void onSizeChanged(int w,int h,int oldW,int oldH){
        if(w==0||h==0)return;
        fit=Math.min((float)w/sheet.getWidth(),(float)h/sheet.getHeight());
        reset();
    }
    void reset(){scaleTo(1,0,0);}
    void change(float factor){scaleTo(zoom*factor,getWidth()/2f,getHeight()/2f);}
    private void scaleTo(float target,float x,float y){
        float next=Math.max(1,Math.min(6,target));
        left=x-(x-left)*next/zoom;
        top=y-(y-top)*next/zoom;
        zoom=next;
        constrain();
        report.accept(Math.round(100*zoom));
    }
    private static float clamp(float v,float offset){
        return offset>=0 ? offset/2 : Math.min(0,Math.max(v,offset));
    }
    private void constrain(){
        float w=sheet.getWidth()*fit*zoom,h=sheet.getHeight()*fit*zoom;
        left=clamp(left,getWidth()-w);
        top=clamp(top,getHeight()-h);
        bounds.set(left,top,left+w,top+h);
        invalidate();
    }
    @Override protected void onDraw(Canvas canvas){
        canvas.drawBitmap(sheet,null,bounds,paint);
    }
    @Override public boolean performClick(){super.performClick();return true;}
    @Override public boolean onTouchEvent(MotionEvent e){
        pinch.onTouchEvent(e);
        taps.onTouchEvent(e);
        int action=e.getActionMasked();
        if(action==MotionEvent.ACTION_DOWN)multiple=false;
        if(e.getPointerCount()>1)multiple=true;
        if(action==MotionEvent.ACTION_MOVE && !multiple && !pinch.isInProgress()){
            left+=e.getX()-lastX;
            top+=e.getY()-lastY;
            constrain();
        }
        lastX=e.getX();
        lastY=e.getY();
        return true;
    }
}
