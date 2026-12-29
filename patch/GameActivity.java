package com.ferrovale.game;

import android.app.Activity;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.opengl.GLSurfaceView;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.View;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

public final class GameActivity extends Activity {
    private GameSurface surface;
    private FrameLayout root;
    private float moveX, moveY, lookX, lookY;
    private float leftStartX, leftStartY, rightLastX, rightLastY;
    private int leftPointer=-1, rightPointer=-1;
    private TextView hud;
    private final Handler gameHandler=new Handler(Looper.getMainLooper());
    private int oreCount, ingotCount, productionSeconds, upgradeLevel;
    private boolean productionRunning;
    private final Runnable productionLoop=new Runnable(){
        @Override public void run(){
            if(!productionRunning || hud==null)return;
            productionSeconds++;
            if(productionSeconds%(upgradeLevel>0?1:2)==0) oreCount++;
            if(productionSeconds%5==0 && oreCount>=3){oreCount-=3;ingotCount++;}
            hud.setText("FERROVALE  //  SETOR 01\nMINÉRIO: "+oreCount+"   LINGOTES: "+ingotCount+
                "\nMineradora: extraindo  •  Esteira: transportando  •  Forno: "+(oreCount>=3?"fundindo":"aguardando minério")+
                "\nArraste à esquerda para andar • à direita para olhar");
            gameHandler.postDelayed(this,1000);
        }
    };

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().getDecorView().setSystemUiVisibility(5894 | 1024 | 512 | 4096);
        root = new FrameLayout(this);
        showMenu();
        setContentView(root);
    }
    private TextView text(String value, int size) {
        TextView t=new TextView(this); t.setText(value); t.setTextColor(Color.WHITE); t.setTextSize(size); t.setGravity(Gravity.CENTER); t.setTextAlignment(View.TEXT_ALIGNMENT_CENTER); t.setIncludeFontPadding(false); return t;
    }
    private GradientDrawable shape(int color,int stroke){
        GradientDrawable d=new GradientDrawable(GradientDrawable.Orientation.TL_BR,new int[]{0xFF26383A,0xFF10191B});
        d.setCornerRadius(22); d.setStroke(2,stroke); return d;
    }
    private TextView label(String value,int size,int color){
        TextView t=text(value,size);t.setTextColor(color);return t;
    }
    private void styleButton(Button b,boolean primary){
        b.setAllCaps(false);b.setGravity(Gravity.CENTER);b.setTextAlignment(View.TEXT_ALIGNMENT_CENTER);b.setTextSize(15);b.setTypeface(Typeface.DEFAULT,Typeface.BOLD);
        b.setTextColor(primary?0xFF10191B:Color.WHITE);
        GradientDrawable d=new GradientDrawable(GradientDrawable.Orientation.LEFT_RIGHT,
            primary?new int[]{0xFFFFC34D,0xFFE28A24}:new int[]{0xFF34494B,0xFF243437});
        d.setCornerRadius(16);d.setStroke(2,primary?0xFFFFD77D:0xFF52696A);b.setBackground(d);
        b.setElevation(5);
    }
    private void saveProgress(){
        getSharedPreferences("ferrovale_save",MODE_PRIVATE).edit()
            .putInt("ore",oreCount).putInt("ingots",ingotCount).putInt("upgrade",upgradeLevel).apply();
    }
    private void showMenu() {
        productionRunning=false;gameHandler.removeCallbacks(productionLoop);saveProgress();
        root.removeAllViews();
        root.setBackground(new GradientDrawable(GradientDrawable.Orientation.TL_BR,
            new int[]{0xFF263B3D,0xFF101719,0xFF080D0F}));
        LinearLayout panel=new LinearLayout(this);panel.setOrientation(LinearLayout.VERTICAL);
        panel.setGravity(Gravity.CENTER);panel.setPadding(18,20,18,18);panel.setBackground(shape(0xEE101A1C,0xFF52696A));
        TextView mark=label("F  /  INDUSTRIAL FRONTIER",10,0xFFFFC34D);
        mark.setLetterSpacing(.18f);
        TextView logo=text("FERROVALE",30);logo.setTypeface(Typeface.DEFAULT,Typeface.BOLD);logo.setLetterSpacing(.12f);
        TextView sub=label("EXPEDIÇÃO  •  SETOR 01",10,0xFF9FB7B2);sub.setLetterSpacing(.14f);
        View line=new View(this);line.setBackgroundColor(0xFF657777);
        TextView desc=text("Construa. Extraia. Automatize.",14);
        TextView detail=label("Uma nova fronteira industrial espera por você.",10,0xFFB4C2BE);
        Button play=new Button(this);play.setText("▶   INICIAR EXPEDIÇÃO");styleButton(play,true);play.setOnClickListener(v->startGame());
        Button settings=new Button(this);settings.setText("⚙   CONFIGURAÇÕES");styleButton(settings,false);settings.setOnClickListener(v->showSettings());
        TextView foot=label("VERSÃO ALPHA 0.4  •  SALVAMENTO AUTOMÁTICO",8,0xFF81918D);
        panel.addView(mark,new LinearLayout.LayoutParams(-1,-2));panel.addView(logo,new LinearLayout.LayoutParams(-1,-2));panel.addView(sub,new LinearLayout.LayoutParams(-1,-2));
        LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(-1,2);lp.setMargins(12,14,12,12);panel.addView(line,lp);
        panel.addView(desc,new LinearLayout.LayoutParams(-1,-2));panel.addView(detail,new LinearLayout.LayoutParams(-1,-2));
        LinearLayout.LayoutParams bp=new LinearLayout.LayoutParams(-1,50);bp.setMargins(0,18,0,8);panel.addView(play,bp);
        LinearLayout.LayoutParams sp=new LinearLayout.LayoutParams(-1,46);sp.setMargins(0,0,0,14);panel.addView(settings,sp);
        panel.addView(foot,new LinearLayout.LayoutParams(-1,-2));
        FrameLayout.LayoutParams p=new FrameLayout.LayoutParams(-1,-2,Gravity.CENTER);p.setMargins(22,0,22,0);root.addView(panel,p);
    }
    private void showSettings() {
        root.removeAllViews();
        LinearLayout panel=new LinearLayout(this);panel.setOrientation(1);panel.setGravity(Gravity.CENTER);
        panel.setPadding(18,20,18,18);panel.setBackground(shape(0xEE101A1C,0xFF52696A));
        TextView title=text("CONFIGURAÇÕES",21);title.setTypeface(Typeface.DEFAULT,Typeface.BOLD);
        panel.addView(title,new LinearLayout.LayoutParams(-1,-2));panel.addView(label("QUALIDADE GRÁFICA",11,0xFFFFC34D),new LinearLayout.LayoutParams(-1,-2));
        panel.addView(text("Alta (experimental)",16),new LinearLayout.LayoutParams(-1,-2));
        panel.addView(label("CONTROLES",11,0xFFFFC34D),new LinearLayout.LayoutParams(-1,-2));
        panel.addView(text("Lado esquerdo: movimentação\nLado direito: câmera",14));
        Button back=new Button(this);back.setText("VOLTAR AO MENU");styleButton(back,false);
        LinearLayout.LayoutParams bp=new LinearLayout.LayoutParams(-1,48);bp.setMargins(0,18,0,0);panel.addView(back,bp);
        back.setOnClickListener(v->showMenu());
        FrameLayout.LayoutParams p=new FrameLayout.LayoutParams(-1,-2,Gravity.CENTER);p.setMargins(22,0,22,0);root.addView(panel,p);
    }
    private void startGame() {
        root.removeAllViews();surface=new GameSurface();root.addView(surface);
        android.content.SharedPreferences saved=getSharedPreferences("ferrovale_save",MODE_PRIVATE);
        oreCount=saved.getInt("ore",0);ingotCount=saved.getInt("ingots",0);upgradeLevel=saved.getInt("upgrade",0);productionSeconds=0;productionRunning=true;
        hud=text("FERROVALE  //  SETOR 01\nMINÉRIO: 0   LINGOTES: 0\nMineradora: iniciando produção\nArraste à esquerda para andar • à direita para olhar",12);
        hud.setGravity(Gravity.TOP|Gravity.LEFT);hud.setPadding(20,18,20,18);hud.setBackgroundColor(0x66091416);
        root.addView(hud,new FrameLayout.LayoutParams(-1,-2,Gravity.TOP));
        TextView pause=text("Ⅱ",24);pause.setBackgroundColor(0x99091416);
        FrameLayout.LayoutParams pp=new FrameLayout.LayoutParams(58,58,Gravity.RIGHT|Gravity.TOP);pp.setMargins(0,12,12,0);root.addView(pause,pp);
        pause.setOnClickListener(v->showMenu());
        Button upgrade=new Button(this);upgrade.setText("MELHORAR MINERADORA • 5 LINGOTES");styleButton(upgrade,false);
        FrameLayout.LayoutParams up=new FrameLayout.LayoutParams(-1,52,Gravity.BOTTOM);up.setMargins(18,0,18,18);root.addView(upgrade,up);
        upgrade.setOnClickListener(v->{
            if(ingotCount<5){Toast.makeText(this,"Você precisa de 5 lingotes.",Toast.LENGTH_SHORT).show();return;}
            ingotCount-=5;upgradeLevel++;saveProgress();
            Toast.makeText(this,"Mineradora melhorada! Extração acelerada.",Toast.LENGTH_SHORT).show();
        });
        root.setOnTouchListener((v,e)->handleTouch(v,e));
        gameHandler.removeCallbacks(productionLoop);gameHandler.postDelayed(productionLoop,1000);
    }
    private boolean handleTouch(View v, MotionEvent e) {
        int action=e.getActionMasked(),index=e.getActionIndex(),id=e.getPointerId(index),w=v.getWidth();
        if(action==MotionEvent.ACTION_DOWN||action==MotionEvent.ACTION_POINTER_DOWN){
            float x=e.getX(index),y=e.getY(index);
            if(x<w*.48f&&leftPointer==-1){leftPointer=id;leftStartX=x;leftStartY=y;}
            else if(rightPointer==-1){rightPointer=id;rightLastX=x;rightLastY=y;}
        }else if(action==MotionEvent.ACTION_MOVE){
            for(int i=0;i<e.getPointerCount();i++){int pid=e.getPointerId(i);float x=e.getX(i),y=e.getY(i);
                if(pid==leftPointer){moveX=clamp((x-leftStartX)/105f);moveY=clamp((y-leftStartY)/105f);}
                if(pid==rightPointer){lookX+=(x-rightLastX)*.0045f;lookY-=(y-rightLastY)*.0045f;rightLastX=x;rightLastY=y;}
            }
        }else if(action==MotionEvent.ACTION_POINTER_UP||action==MotionEvent.ACTION_UP||action==MotionEvent.ACTION_CANCEL){
            if(id==leftPointer||action==MotionEvent.ACTION_CANCEL){leftPointer=-1;moveX=moveY=0;}
            if(id==rightPointer||action==MotionEvent.ACTION_CANCEL)rightPointer=-1;
        }
        if(surface!=null)surface.setInput(moveX,moveY,lookX,lookY);return true;
    }
    private static float clamp(float x){return Math.max(-1f,Math.min(1f,x));}
    @Override protected void onPause(){productionRunning=false;gameHandler.removeCallbacks(productionLoop);saveProgress();super.onPause();if(surface!=null)surface.onPause();}
    @Override protected void onResume(){super.onResume();if(surface!=null)surface.onResume();}
    private final class GameSurface extends GLSurfaceView {
        private final GameRenderer renderer;
        GameSurface(){super(GameActivity.this);setEGLContextClientVersion(3);renderer=new GameRenderer();setRenderer(renderer);setRenderMode(GLSurfaceView.RENDERMODE_CONTINUOUSLY);}
        void setInput(float x,float y,float yaw,float pitch){renderer.setInput(x,y,yaw,pitch);}
    }
}
