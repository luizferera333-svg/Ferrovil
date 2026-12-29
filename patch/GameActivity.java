package com.ferrovale.game;

import android.app.Activity;
import android.graphics.Color;
import android.graphics.Typeface;
import android.opengl.GLSurfaceView;
import android.os.Bundle;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.View;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;

public final class GameActivity extends Activity {
    private GameSurface surface;
    private FrameLayout root;
    private float moveX, moveY, lookX, lookY;
    private float leftStartX, leftStartY, rightLastX, rightLastY;
    private int leftPointer=-1, rightPointer=-1;
    private TextView hud;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().getDecorView().setSystemUiVisibility(5894 | 1024 | 512 | 4096);
        root = new FrameLayout(this);
        showMenu();
        setContentView(root);
    }
    private TextView text(String value, int size) {
        TextView t=new TextView(this); t.setText(value); t.setTextColor(Color.WHITE); t.setTextSize(size); t.setGravity(Gravity.CENTER); return t;
    }
    private void showMenu() {
        root.removeAllViews();
        LinearLayout panel=new LinearLayout(this); panel.setOrientation(LinearLayout.VERTICAL); panel.setGravity(Gravity.CENTER); panel.setPadding(34,30,34,30); panel.setBackgroundColor(0xEE101A1C);
        TextView logo=text("FERROVALE",36); logo.setTypeface(Typeface.DEFAULT,Typeface.BOLD); logo.setLetterSpacing(.16f);
        TextView sub=text("FRONTIER INDUSTRIES  //  BUILD 0.2",11); sub.setTextColor(0xFF9BB7B0);
        TextView desc=text("Construa. Extraia. Automatize.",16);
        Button play=new Button(this); play.setText("INICIAR EXPEDIÇÃO"); play.setOnClickListener(v->startGame());
        Button settings=new Button(this); settings.setText("CONFIGURAÇÕES"); settings.setOnClickListener(v->showSettings());
        TextView foot=text("ALPHA DE DESENVOLVIMENTO • PROGRESSO NÃO SALVO",10); foot.setTextColor(0xFF81918D);
        panel.addView(logo); panel.addView(sub); panel.addView(desc); panel.addView(play,new LinearLayout.LayoutParams(-1,60)); panel.addView(settings,new LinearLayout.LayoutParams(-1,54)); panel.addView(foot);
        FrameLayout.LayoutParams p=new FrameLayout.LayoutParams(-1,-2,Gravity.CENTER); p.setMargins(28,0,28,0); root.addView(panel,p);
    }
    private void showSettings() {
        root.removeAllViews(); LinearLayout panel=new LinearLayout(this); panel.setOrientation(1); panel.setGravity(Gravity.CENTER); panel.setPadding(28,28,28,28); panel.setBackgroundColor(0xEE101A1C);
        panel.addView(text("CONFIGURAÇÕES",25)); panel.addView(text("Qualidade gráfica: ALTA (experimental)",15)); panel.addView(text("Controles: lado esquerdo movimenta • lado direito câmera",13));
        Button back=new Button(this); back.setText("VOLTAR"); back.setOnClickListener(v->showMenu()); panel.addView(back);
        FrameLayout.LayoutParams p=new FrameLayout.LayoutParams(-1,-2,Gravity.CENTER); p.setMargins(24,0,24,0); root.addView(panel,p);
    }
    private void startGame() {
        root.removeAllViews(); surface=new GameSurface(); root.addView(surface);
        hud=text("FERROVALE  //  SETOR 01\nArraste à esquerda para andar • à direita para olhar",12); hud.setGravity(Gravity.TOP|Gravity.LEFT); hud.setPadding(20,18,20,18); hud.setBackgroundColor(0x66091416);
        root.addView(hud,new FrameLayout.LayoutParams(-1,-2,Gravity.TOP));
        TextView pause=text("Ⅱ",24); pause.setBackgroundColor(0x99091416); FrameLayout.LayoutParams pp=new FrameLayout.LayoutParams(58,58,Gravity.RIGHT|Gravity.TOP); pp.setMargins(0,12,12,0); root.addView(pause,pp); pause.setOnClickListener(v->showMenu());
        root.setOnTouchListener((v,e)->handleTouch(v,e));
    }
    private boolean handleTouch(View v, MotionEvent e) {
        int action=e.getActionMasked(), index=e.getActionIndex(), id=e.getPointerId(index), w=v.getWidth();
        if(action==MotionEvent.ACTION_DOWN || action==MotionEvent.ACTION_POINTER_DOWN) {
            float x=e.getX(index), y=e.getY(index);
            if(x<w*.48f && leftPointer==-1) { leftPointer=id; leftStartX=x; leftStartY=y; }
            else if(rightPointer==-1) { rightPointer=id; rightLastX=x; rightLastY=y; }
        } else if(action==MotionEvent.ACTION_MOVE) {
            for(int i=0;i<e.getPointerCount();i++) { int pid=e.getPointerId(i); float x=e.getX(i),y=e.getY(i);
                if(pid==leftPointer) { moveX=clamp((x-leftStartX)/105f); moveY=clamp((y-leftStartY)/105f); }
                if(pid==rightPointer) { lookX+=(x-rightLastX)*.0045f; lookY-=(y-rightLastY)*.0045f; rightLastX=x; rightLastY=y; }
            }
        } else if(action==MotionEvent.ACTION_POINTER_UP || action==MotionEvent.ACTION_UP || action==MotionEvent.ACTION_CANCEL) {
            if(id==leftPointer || action==MotionEvent.ACTION_CANCEL) { leftPointer=-1; moveX=moveY=0; }
            if(id==rightPointer || action==MotionEvent.ACTION_CANCEL) rightPointer=-1;
        }
        if(surface!=null) surface.setInput(moveX,moveY,lookX,lookY); return true;
    }
    private static float clamp(float x){return Math.max(-1f,Math.min(1f,x));}
    @Override protected void onPause(){super.onPause();if(surface!=null)surface.onPause();}
    @Override protected void onResume(){super.onResume();if(surface!=null)surface.onResume();}
    private final class GameSurface extends GLSurfaceView {
        private final GameRenderer renderer;
        GameSurface(){super(GameActivity.this);setEGLContextClientVersion(3);renderer=new GameRenderer();setRenderer(renderer);setRenderMode(GLSurfaceView.RENDERMODE_CONTINUOUSLY);}
        void setInput(float x,float y,float yaw,float pitch){renderer.setInput(x,y,yaw,pitch);}
    }
}