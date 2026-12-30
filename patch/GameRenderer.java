package com.ferrovale.game;

import android.opengl.GLES30;
import android.opengl.GLSurfaceView;
import android.opengl.Matrix;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.FloatBuffer;
import javax.microedition.khronos.egl.EGLConfig;
import javax.microedition.khronos.opengles.GL10;

final class GameRenderer implements GLSurfaceView.Renderer {
    static { System.loadLibrary("ferrovale"); }
    private int program, mvpLoc, colorLoc, metallicLoc, roughnessLoc, cameraLoc, timeLoc;
    private FloatBuffer vertices;
    private final float[] projection=new float[16], view=new float[16], vp=new float[16], model=new float[16], mvp=new float[16];
    private volatile float inputX,inputY,yaw,pitch;
    private float px=0, pz=4, vx=0, vz=0, last;
    private int vertexCount;
    void setInput(float x,float y,float a,float b){inputX=x;inputY=y;yaw=a;pitch=b;}
    @Override public void onSurfaceCreated(GL10 gl,EGLConfig config){
        GLES30.glClearColor(0.55f,0.70f,0.80f,1f); GLES30.glEnable(GLES30.GL_DEPTH_TEST);
        String vs="#version 300 es\n"+
            "layout(location=0) in vec3 p; uniform mat4 uMVP; out vec3 vWorld;\n"+
            "void main(){vWorld=p;gl_Position=uMVP*vec4(p,1.0);}";
        String fs="#version 300 es\n"+
            "precision highp float; in vec3 vWorld; out vec4 fragColor;\n"+
            "uniform vec4 uColor; uniform float uMetallic; uniform float uRoughness; uniform vec3 uCamera; uniform float uTime;\n"+
            "const float PI=3.14159265359;\n"+
            "float hash31(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z); }\n"+
            "float valueNoise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);float a=hash31(vec3(i,0.0)),b=hash31(vec3(i+vec2(1.0,0.0),0.0)),c=hash31(vec3(i+vec2(0.0,1.0),0.0)),d=hash31(vec3(i+vec2(1.0),0.0));return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);}\n"+
            "float terrainFbm(vec2 p){float v=0.0;float amp=.55;for(int i=0;i<4;i++){v+=valueNoise(p)*amp;p=p*2.03+vec2(13.7,7.1);amp*=.5;}return v;}\n"+
            "float distributionGGX(vec3 N,vec3 H,float r){float a=r*r;float a2=a*a;float nh=max(dot(N,H),0.0);float d=nh*nh*(a2-1.0)+1.0;return a2/max(PI*d*d,.0001);}\n"+
            "float geometrySchlick(float nv,float r){float k=(r+1.0);k=k*k/8.0;return nv/(nv*(1.0-k)+k);}\n"+
            "vec3 fresnelSchlick(float hv,vec3 F0){return F0+(1.0-F0)*pow(1.0-hv,5.0);}\n"+
            "void main(){vec3 N=normalize(cross(dFdx(vWorld),dFdy(vWorld)));N=faceforward(N,normalize(uCamera-vWorld),N);\n"+
            "float grain=hash31(floor(vWorld*vec3(31.0,47.0,31.0)));float broad=sin(vWorld.x*2.1+sin(vWorld.z*1.7))*sin(vWorld.y*3.0+vWorld.z);\n"+
            "vec3 albedo=uColor.rgb*(.91+.10*grain+.025*broad);\n"+
            "if(distance(uColor.rgb,vec3(.10,.38,.48))<.08){float wave1=sin(vWorld.x*.72+uTime*1.8+sin(vWorld.z*.24));float wave2=sin(vWorld.z*1.13-uTime*1.25+vWorld.x*.18);float ripple=wave1*wave2;albedo*=.91+.10*ripple;albedo+=vec3(.025,.055,.065)*max(ripple,0.0);}\n"+
            "if(distance(uColor.rgb,vec3(.24,.32,.23))<.055){float slope=1.0-max(N.y,0.0);float high=smoothstep(5.0,17.0,vWorld.y);float radial=length(vWorld.xz);float dry=smoothstep(42.0,115.0,abs(vWorld.x)+abs(vWorld.z)*.32);float forest=1.0-smoothstep(18.0,72.0,abs(vWorld.x-(-92.0))+abs(vWorld.z+12.0)*.72);float plateau=smoothstep(48.0,105.0,vWorld.x+vWorld.z*.30);vec3 grass=mix(vec3(.27,.42,.19),vec3(.40,.46,.24),dry);grass=mix(grass,vec3(.17,.34,.17),forest*.78);grass=mix(grass,vec3(.49,.37,.20),plateau*.72);vec3 soil=mix(vec3(.38,.29,.19),vec3(.48,.33,.18),plateau);vec3 stone=mix(vec3(.42,.44,.40),vec3(.51,.44,.33),plateau);albedo=mix(grass,soil,smoothstep(.12,.48,slope)*.72);albedo=mix(albedo,stone,smoothstep(.38,.72,slope)*.82);albedo=mix(albedo,vec3(.43,.43,.40),high*.30);float macroTex=terrainFbm(vWorld.xz*.115);float microTex=terrainFbm(vWorld.xz*1.35);float pebble=smoothstep(.69,.86,valueNoise(vWorld.xz*2.8));float textureMix=(macroTex-.5)*.24+(microTex-.5)*.18;albedo*=1.0+textureMix;albedo=mix(albedo,albedo*vec3(.72,.67,.56),pebble*smoothstep(.12,.52,slope)*.30);float streak=sin(vWorld.x*3.7+terrainFbm(vWorld.xz*.24)*5.0)*sin(vWorld.z*4.1);albedo*=.97+.035*streak;float terrainLuma=dot(albedo,vec3(.299,.587,.114));albedo=mix(vec3(terrainLuma),albedo,1.48);albedo*=1.16;albedo*=.91+.10*grain+.025*broad;}\n"+
            "float rough=clamp(uRoughness+.08*(grain-.5),.08,.98);\n"+
            "vec3 V=normalize(uCamera-vWorld);vec3 F0=mix(vec3(.04),albedo,uMetallic);vec3 Lo=vec3(0.0);\n"+
            "vec3 lightDir=normalize(vec3(-.45+sin(uTime*.035)*.10,.82,.36+cos(uTime*.035)*.10));vec3 H=normalize(V+lightDir);float nl=max(dot(N,lightDir),0.0);float nv=max(dot(N,V),.001);\n"+
            "float D=distributionGGX(N,H,rough);float G=geometrySchlick(nv,rough)*geometrySchlick(nl,rough);vec3 F=fresnelSchlick(max(dot(H,V),0.0),F0);\n"+
            "vec3 spec=(D*G*F)/max(4.0*nv*nl,.001);vec3 kd=(vec3(1.0)-F)*(1.0-uMetallic);\n"+
            "Lo+=(kd*albedo/PI+spec)*vec3(3.0,2.95,2.75)*nl;vec3 fillDir=normalize(vec3(.55,.35,-.6));float fill=max(dot(N,fillDir),0.0);\n"+
            "float horizonOcclusion=1.0-smoothstep(.12,.82,N.y);float groundOcclusion=1.0-smoothstep(-1.5,5.5,vWorld.y);float creviceShade=1.0-.20*horizonOcclusion-.10*groundOcclusion;\n"+
            "Lo+=albedo*mix(vec3(.23,.27,.29),vec3(.39,.45,.47),clamp(N.y*.5+.5,0.0,1.0))*fill*(1.0-uMetallic*.55);vec3 color=(albedo*mix(vec3(.21,.25,.27),vec3(.34,.40,.42),clamp(N.y*.5+.5,0.0,1.0))+Lo)*creviceShade;\n"+
            "color=color/(color+vec3(1.0));color=pow(color,vec3(1.0/2.2));float fog=smoothstep(145.0,360.0,length(uCamera-vWorld));vec3 sky=mix(vec3(.55,.70,.80),vec3(.76,.79,.78),clamp(vWorld.y*.012+.35,0.0,1.0));color=mix(color,sky,fog*.58);fragColor=vec4(color,uColor.a);}";
        int v=shader(GLES30.GL_VERTEX_SHADER,vs), f=shader(GLES30.GL_FRAGMENT_SHADER,fs); program=GLES30.glCreateProgram(); GLES30.glAttachShader(program,v); GLES30.glAttachShader(program,f); GLES30.glLinkProgram(program);
        int[] linked={0};GLES30.glGetProgramiv(program,GLES30.GL_LINK_STATUS,linked,0);if(linked[0]==0)throw new RuntimeException("Falha no shader PBR: "+GLES30.glGetProgramInfoLog(program));
        mvpLoc=GLES30.glGetUniformLocation(program,"uMVP"); colorLoc=GLES30.glGetUniformLocation(program,"uColor");
        metallicLoc=GLES30.glGetUniformLocation(program,"uMetallic");roughnessLoc=GLES30.glGetUniformLocation(program,"uRoughness");cameraLoc=GLES30.glGetUniformLocation(program,"uCamera");timeLoc=GLES30.glGetUniformLocation(program,"uTime");
        float[] data=buildTerrain(); vertexCount=data.length/3;
        ByteBuffer bb=ByteBuffer.allocateDirect(data.length*4).order(ByteOrder.nativeOrder()); vertices=bb.asFloatBuffer(); vertices.put(data).position(0);
    }
    private int shader(int type,String src){int s=GLES30.glCreateShader(type);GLES30.glShaderSource(s,src);GLES30.glCompileShader(s);return s;}
    private float[] buildTerrain(){int n=384;float[] a=new float[n*n*6*3];int k=0;for(int z=0;z<n-1;z++)for(int x=0;x<n-1;x++){float x0=x-n/2f,x1=x0+1,z0=z-n/2f,z1=z0+1;float h00=height(x0,z0),h10=height(x1,z0),h01=height(x0,z1),h11=height(x1,z1);float[][] q={{x0,h00,z0},{x1,h10,z0},{x0,h01,z1},{x1,h10,z0},{x1,h11,z1},{x0,h01,z1}};for(float[] p:q)for(float t:p)a[k++]=t;}return a;}
    private float riverX(float z){return 38+(float)Math.sin(z*.035f)*13+(float)Math.sin(z*.11f)*3;}
    private float height(float x,float z){
        double broad=5.8*Math.sin(x*.021+Math.sin(z*.018))*Math.cos(z*.024)
                +3.6*Math.sin((x+z)*.034)+2.0*Math.cos((x-z)*.047);
        double rolling=1.65*Math.sin(x*.073+Math.sin(z*.052)*1.8)*Math.cos(z*.068)
                +.72*Math.sin(x*.19+z*.13)*Math.cos(z*.17-x*.08);
        double ridgeWave=Math.sin(x*.014+z*.019+Math.sin(z*.011)*1.4);
        double ridge=Math.pow(Math.max(0.0,1.0-Math.abs(ridgeWave)),2.0)*8.5;
        double plateauMask=smooth((float)(x*.55-z*.18),-28f,48f);
        double plateau=plateauMask*(2.0+1.7*Math.sin(x*.025)*Math.cos(z*.022));
        double d=Math.sqrt(x*x+(z+12)*(z+12));
        double flatten=smooth((float)d,17f,44f);
        double riverDist=x-riverX(z);
        double riverCut=3.8*Math.exp(-(riverDist*riverDist)/23.0);
        double bankShoulder=1.15*Math.exp(-Math.pow(Math.abs(riverDist)-7.0,2.0)/18.0);
        float terrain=(float)((broad+rolling+ridge+plateau)*flatten-riverCut-bankShoulder);
        float caveWidth=1.0f-smooth(Math.abs(x+58f),2.2f,3.5f);
        float caveLength=smooth(z,-78f,-72f)*(1.0f-smooth(z,-40f,-34f));
        return terrain-7.0f*caveWidth*caveLength;
    }
    private float smooth(float value,float edge0,float edge1){float t=Math.max(0f,Math.min(1f,(value-edge0)/(edge1-edge0)));return t*t*(3f-2f*t);}
    @Override public void onSurfaceChanged(GL10 gl,int w,int h){GLES30.glViewport(0,0,w,h);Matrix.perspectiveM(projection,0,68f,(float)w/h,.08f,420f);}
    @Override public void onDrawFrame(GL10 gl){
        long now=System.nanoTime();float dt=last==0?0.016f:Math.min(.04f,(now-last)/1e9f);last=now;
        float cy=(float)Math.cos(yaw), sy=(float)Math.sin(yaw);float tx=(inputX*cy-inputY*sy), tz=(inputX*sy+inputY*cy);
        float targetX=tx*7.2f,targetZ=tz*7.2f;float blend=1f-(float)Math.exp(-7.0f*dt);vx+=(targetX-vx)*blend;vz+=(targetZ-vz)*blend;px+=vx*dt;pz+=vz*dt;
        // Jogador em primeira pessoa: posição acompanha o relevo e permanece apoiada no chão.
        float groundY=height(px,pz);
        float eyeX=px,eyeY=groundY+1.72f,eyeZ=pz;
        float lookYaw=yaw,lookPitch=Math.max(-.72f,Math.min(.72f,pitch));
        float dx=(float)Math.sin(lookYaw)*(float)Math.cos(lookPitch),dy=(float)Math.sin(lookPitch),dz=-(float)Math.cos(lookYaw)*(float)Math.cos(lookPitch);
        Matrix.setLookAtM(view,0,eyeX,eyeY,eyeZ,eyeX+dx,eyeY+dy,eyeZ+dz,0,1,0);Matrix.multiplyMM(vp,0,projection,0,view,0);
        GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT|GLES30.GL_DEPTH_BUFFER_BIT);GLES30.glUseProgram(program);
        GLES30.glUniform3f(cameraLoc,eyeX,eyeY,eyeZ);GLES30.glUniform1f(timeLoc,now/1000000000f);
        Matrix.setIdentityM(model,0);System.arraycopy(vp,0,mvp,0,16);GLES30.glUniformMatrix4fv(mvpLoc,1,false,mvp,0);
        setMaterial(.24f,.32f,.23f);GLES30.glEnableVertexAttribArray(0);GLES30.glVertexAttribPointer(0,3,GLES30.GL_FLOAT,false,0,vertices);GLES30.glDrawArrays(GLES30.GL_TRIANGLES,0,vertexCount);

        drawWorldDecorations(now);
        drawExplorationLandmarks(now);

        // Piso industrial e faixa de circulação
        drawBox(0,.08f,-10,20,.16f,12,.20f,.22f,.21f);
        drawBox(0,.18f,-10,18,.08f,10,.31f,.32f,.29f);
        drawBox(0,.235f,-10,1.8f,.025f,10,.78f,.61f,.12f);
        for(int z=-14;z<-5;z+=2) drawBox(0,.255f,z,.10f,.025f,.85f,.12f,.13f,.12f);

        // Esteira transportadora: correia, longarinas, roletes e pés
        drawBox(-1,.75f,-6,11,.22f,1.15f,.10f,.12f,.12f);
        drawBox(-1,.90f,-6,10.7f,.08f,.95f,.62f,.48f,.25f);
        drawBox(-1,1.02f,-6,10.8f,.07f,.08f,.75f,.58f,.18f);
        for(int i=0;i<9;i++){
            float x=-5.8f+i*1.2f;
            drawBox(x,.48f,-6,.13f,.62f,1.05f,.22f,.25f,.25f);
            drawCylinder(x,.87f,-6,.13f,.72f,.22f,.23f,.23f,12);
        }

        // Mineradora de perfuração com torre, cabine, trilhos e broca
        drawBox(-5,.55f,-10,3.5f,.35f,3.4f,.10f,.12f,.13f);
        drawBox(-6.15f,.35f,-10,1.0f,.30f,2.7f,.20f,.22f,.22f);
        drawBox(-3.85f,.35f,-10,1.0f,.30f,2.7f,.20f,.22f,.22f);
        drawBox(-5,1.35f,-10,3.1f,2.5f,3.0f,.25f,.30f,.31f);
        drawBox(-5,2.72f,-10,2.2f,.22f,2.1f,.48f,.50f,.46f);
        drawBox(-5,1.45f,-8.42f,1.2f,.85f,.12f,.76f,.43f,.12f);
        drawBox(-5,3.35f,-10,1.15f,.35f,1.15f,.18f,.20f,.20f);
        drawBox(-5,4.75f,-10,.38f,2.65f,.38f,.72f,.54f,.12f);
        drawBox(-5,6.12f,-10,1.1f,.25f,1.1f,.24f,.27f,.27f);
        drawCylinder(-5,1.10f,-10,.22f,2.2f,.58f,.60f,.58f,12);
        drawBox(-5,2.15f,-10,.75f,.20f,.75f,.78f,.59f,.12f);
        drawBox(-6.62f,1.42f,-8.39f,.16f,.42f,.08f,.95f,.68f,.12f);
        drawBox(-3.38f,1.42f,-8.39f,.16f,.42f,.08f,.95f,.68f,.12f);
        drawBox(-5,6.35f,-10,.68f,.12f,.68f,.95f,.66f,.12f);

        // Triturador: funil superior, câmara e descarga
        drawBox(1,1.4f,-11,3.2f,2.7f,3.1f,.29f,.27f,.22f);
        drawBox(1,3.05f,-11,1.15f,.65f,1.15f,.22f,.25f,.25f);
        drawBox(1,4.0f,-11,.72f,1.35f,.72f,.30f,.33f,.33f);
        drawBox(1,4.72f,-11,.95f,.16f,.95f,.13f,.15f,.15f);
        drawBox(1,1.5f,-9.38f,1.5f,1.0f,.12f,.85f,.48f,.10f);
        drawBox(1,.72f,-8.4f,.75f,.65f,1.5f,.15f,.17f,.17f);
        drawCylinder(1,1.8f,-11,.58f,1.2f,.72f,.34f,.12f,16);
        drawBox(1,3.52f,-11,2.35f,.12f,2.35f,.92f,.62f,.12f);
        drawBox(1,.88f,-8.30f,.95f,.12f,.32f,.86f,.58f,.12f);

        // Forno de fundição com porta incandescente e chaminé
        drawBox(5,1.55f,-10,2.8f,3.1f,2.7f,.32f,.36f,.37f);
        drawBox(5,3.2f,-10,2.3f,.25f,2.2f,.48f,.51f,.48f);
        drawBox(5,1.15f,-8.60f,1.25f,1.25f,.12f,.95f,.34f,.06f);
        drawBox(5,1.15f,-8.51f,.75f,.78f,.08f,.98f,.57f,.12f);
        drawBox(5,3.75f,-10,1.05f,.9f,1.05f,.26f,.29f,.29f);
        drawCylinder(5,4.2f,-10,.48f,3.4f,.29f,.31f,.31f,16);
        drawCylinder(5,5.95f,-10,.62f,.28f,.16f,.18f,.18f,16);
        drawBox(5,1.18f,-8.43f,.88f,.88f,.05f,1.0f,.32f,.035f);
        drawBox(5,2.05f,-8.43f,1.05f,.10f,.08f,.96f,.55f,.12f);
        drawBox(5,5.65f,-10,.78f,.12f,.78f,.90f,.48f,.10f);

        // Tanques de armazenamento e tubulações
        drawCylinder(8,1.45f,-13,1.0f,2.9f,.60f,.65f,.64f,20);
        drawCylinder(8,2.95f,-13,1.08f,.18f,.35f,.38f,.37f,20);
        drawCylinder(10.5f,1.1f,-13,.72f,2.2f,.48f,.53f,.52f,20);
        drawBox(8,3.15f,-13,.16f,.65f,.16f,.68f,.70f,.66f);
        drawBox(6.8f,2.2f,-12,2.4f,.18f,.18f,.67f,.70f,.66f);
        drawBox(9.6f,2.0f,-13,2.2f,.16f,.16f,.67f,.70f,.66f);
        drawBox(7.1f,.55f,-14,.18f,1.1f,.18f,.78f,.49f,.12f);
        drawBox(10.1f,.55f,-14,.18f,1.1f,.18f,.78f,.49f,.12f);
        drawCylinder(8,1.45f,-13,1.04f,.16f,.88f,.60f,.13f,20);
        drawCylinder(10.5f,1.1f,-13,.76f,.14f,.88f,.60f,.13f,20);

        // Galpão de manutenção com pórticos e cobertura
        drawBox(0,1.7f,-20,14,3.4f,5,.22f,.26f,.27f);
        drawBox(0,3.5f,-20,14,.22f,5,.38f,.41f,.40f);
        drawBox(0,1.45f,-17.42f,7.2f,2.8f,.12f,.12f,.15f,.15f);
        for(int i=-6;i<=6;i+=3){
            drawBox(i,1.8f,-17.35f,.16f,3.1f,.16f,.72f,.52f,.13f);
            drawBox(i,3.35f,-20, .16f,.22f,5.2f,.72f,.52f,.13f);
        }
        drawBox(0,1.4f,-17.25f,3.2f,2.6f,.08f,.25f,.30f,.30f);
        drawBox(0,1.4f,-17.18f,2.5f,2.0f,.06f,.13f,.17f,.17f);

        // Sinalização de segurança e luminárias
        for(int i=-6;i<=6;i+=3){
            drawBox(i,.48f,-14,.18f,.95f,.18f,.82f,.57f,.10f);
            drawBox(i,1.0f,-14,.35f,.18f,.35f,.92f,.78f,.34f);
        }
        drawBox(-8,.9f,-8,.12f,1.8f,.12f,.65f,.68f,.65f);
        drawBox(-8,1.82f,-8,.65f,.16f,.65f,.82f,.69f,.28f);

        // Detalhamento industrial: chassi, reforços, motores e painéis de manutenção
        // Mineradora: esteiras laterais, roletes, guias da coluna e conjunto hidráulico
        for(int side=-1;side<=1;side+=2){
            float sx=-5+side*1.72f;
            drawBox(sx,.48f,-10, .22f,.48f,3.0f,.16f,.18f,.18f);
            for(int rz=0;rz<4;rz++) drawCylinder(sx,.52f,-11.15f+rz*.76f,.20f,.16f,.38f,.40f,.39f,12);
            drawBox(sx,1.55f,-10,.12f,2.05f,.12f,.72f,.75f,.72f);
            drawBox(sx,2.55f,-10,.28f,.12f,.30f,.88f,.59f,.12f);
        }
        drawBox(-5,3.95f,-10,.82f,.16f,.82f,.14f,.16f,.16f);
        drawBox(-5,4.10f,-10,.22f,.30f,.22f,.86f,.62f,.14f);
        drawCylinder(-5,2.95f,-10,.16f,.62f,.78f,.80f,.78f,12);
        drawBox(-5,1.05f,-8.30f,.72f,.65f,.12f,.18f,.22f,.23f);
        drawBox(-5,1.08f,-8.22f,.48f,.42f,.05f,.10f,.46f,.53f);
        drawBox(-5.72f,.72f,-8.18f,.12f,.12f,.12f,.90f,.64f,.12f);

        // Triturador: funil inclinado em camadas, motor lateral e proteções
        drawBox(-.72f,2.75f,-11, .22f,1.65f,1.55f,.40f,.42f,.39f);
        drawBox(2.72f,2.75f,-11, .22f,1.65f,1.55f,.40f,.42f,.39f);
        drawBox(1,2.10f,-9.38f,2.55f,.16f,.16f,.78f,.59f,.12f);
        drawBox(2.85f,1.35f,-11,.85f,.72f,.90f,.13f,.16f,.17f);
        drawCylinder(3.35f,1.35f,-11,.32f,.72f,.72f,.75f,.72f,16);
        drawBox(1,4.88f,-11,1.25f,.18f,1.25f,.75f,.58f,.12f);
        drawBox(1,4.99f,-11,.72f,.08f,.72f,.16f,.18f,.18f);

        // Forno: moldura da boca, travessas, válvulas e reforços da chaminé
        drawBox(5,1.10f,-8.48f,1.55f,.12f,.16f,.20f,.22f,.22f);
        drawBox(4.30f,1.55f,-8.48f,.12f,.95f,.16f,.20f,.22f,.22f);
        drawBox(5.70f,1.55f,-8.48f,.12f,.95f,.16f,.20f,.22f,.22f);
        drawBox(5,2.02f,-8.48f,1.55f,.12f,.16f,.20f,.22f,.22f);
        drawCylinder(5.72f,2.65f,-9.0f,.22f,.35f,.78f,.60f,.13f,12);
        drawBox(5.72f,2.88f,-9.0f,.42f,.08f,.12f,.78f,.60f,.13f);
        drawBox(5,4.85f,-10,1.02f,.12f,1.02f,.18f,.20f,.20f);
        drawBox(5,5.18f,-10,.78f,.12f,.78f,.18f,.20f,.20f);

        // Tubulações de processo, flanges e válvulas manuais
        drawCylinder(7.05f,2.18f,-12.0f,.14f,1.35f,.72f,.75f,.70f,16);
        drawCylinder(7.05f,2.85f,-12.0f,.23f,.12f,.86f,.61f,.13f,16);
        drawCylinder(9.65f,1.75f,-13.0f,.16f,1.10f,.72f,.75f,.70f,16);
        drawBox(7.05f,1.35f,-12.0f,.48f,.10f,.48f,.18f,.20f,.20f);
        drawBox(9.65f,1.20f,-13.0f,.48f,.10f,.48f,.18f,.20f,.20f);
        drawBox(8.30f,2.25f,-11.80f,.16f,.16f,.48f,.88f,.62f,.13f);

        // Esteira: proteções laterais e estações de roletes adicionais
        for(int i=0;i<8;i++){
            float x=-5.4f+i*1.25f;
            drawBox(x,1.12f,-6,.06f,.22f,1.18f,.72f,.55f,.14f);
            drawCylinder(x,.78f,-6,.12f,.78f,.35f,.37f,.35f,12);
        }
        drawBox(-1,.62f,-6,10.4f,.10f,1.22f,.08f,.09f,.09f);
        drawBox(4.25f,.88f,-6,.18f,.55f,1.22f,.82f,.58f,.12f);

        // Acabamento visual: painéis rebaixados, parafusos e grelhas de ventilação
        // Mineradora: painel de manutenção frontal e reforços metálicos
        drawBox(-5.0f,1.35f,-8.345f,.82f,.52f,.045f,.12f,.15f,.16f);
        drawBox(-5.0f,1.35f,-8.315f,.68f,.38f,.025f,.24f,.29f,.30f);
        for(int row=0;row<3;row++){
            drawBox(-5.0f,1.10f+row*.16f,-8.292f,.48f,.035f,.018f,.08f,.10f,.11f);
        }
        for(int side=-1;side<=1;side+=2){
            drawCylinder(-5.0f+side*.48f,1.66f,-8.30f,.055f,.045f,.78f,.80f,.78f,8);
            drawCylinder(-5.0f+side*.48f,1.04f,-8.30f,.055f,.045f,.78f,.80f,.78f,8);
        }
        // Triturador: reforços de canto e grelha de ventilação do motor
        for(int side=-1;side<=1;side+=2){
            drawBox(1.0f+side*1.28f,1.55f,-9.285f,.12f,1.55f,.08f,.12f,.14f,.14f);
        }
        drawBox(2.85f,1.35f,-10.535f,.58f,.42f,.055f,.10f,.12f,.13f);
        for(int vent=0;vent<4;vent++){
            drawBox(2.85f,1.20f+vent*.10f,-10.495f,.42f,.025f,.025f,.58f,.62f,.62f);
        }
        // Forno: moldura externa, placas de blindagem e parafusos
        drawBox(5.0f,1.55f,-8.515f,1.82f,1.65f,.10f,.14f,.16f,.17f);
        drawBox(5.0f,1.55f,-8.455f,1.58f,1.40f,.035f,.34f,.37f,.37f);
        drawBox(5.0f,2.40f,-8.425f,1.88f,.12f,.08f,.72f,.55f,.13f);
        for(int side=-1;side<=1;side+=2){
            drawCylinder(5.0f+side*.78f,2.22f,-8.39f,.055f,.05f,.78f,.80f,.78f,8);
            drawCylinder(5.0f+side*.78f,.88f,-8.39f,.055f,.05f,.78f,.80f,.78f,8);
        }

        // Indicadores de operação e mecanismo hidráulico animado da mineradora
        float machineTime=now/1_000_000_000f;
        float beaconPulse=.55f+.45f*(float)Math.sin(machineTime*5.0f);
        drawBox(-5,6.58f,-10,.38f,.12f,.38f,.16f,.18f,.18f);
        drawBox(-5+(float)Math.cos(machineTime*2.8f)*.32f,6.78f,-10+(float)Math.sin(machineTime*2.8f)*.32f,.18f,.16f,.18f,1.0f,.48f*beaconPulse,.04f);
        float pistonY=1.45f+.22f*(float)Math.sin(machineTime*2.2f);
        drawBox(-6.82f,pistonY,-10,.18f,.62f,.18f,.72f,.75f,.74f);
        drawBox(-6.82f,pistonY-.34f,-10,.34f,.14f,.34f,.18f,.20f,.20f);
        // Luz de funcionamento no triturador
        drawBox(1,2.25f,-9.28f,.30f,.20f,.035f,.15f+.10f*beaconPulse,.90f,.22f);

        // Materia-prima visivel viajando pela esteira
        float beltPhase=(now/1_000_000_000f*1.05f)%10.0f;
        for(int i=0;i<4;i++){
            float bx=-5.8f+((beltPhase+i*2.5f)%10.0f);
            drawBox(bx,1.055f,-6,.34f,.22f,.34f,.30f,.32f,.31f);
            drawBox(bx-.04f,1.18f,-6.02f,.16f,.08f,.18f,.43f,.45f,.42f);
        }

        // Brilho pulsante da boca do forno
        float furnaceGlow=.72f+.22f*(float)Math.sin(now/350_000_000.0);
        drawBox(5,1.18f,-8.34f,.56f,.56f,.025f,1.0f,.24f*furnaceGlow,.025f);
    }
    private void drawWorldDecorations(long now){
        // Paredoes rochosos formando um vale amplo
        for(int i=0;i<52;i++){double a=i*Math.PI*2/52.0;float radius=125+(i%5)*10;float x=(float)Math.cos(a)*radius,z=-12+(float)Math.sin(a)*radius;float h=12+(i%7)*3.1f,w=12+(i%5)*4,ground=height(x,z);drawRock(x,ground+h*.28f,z,w*.72f,h*.78f,w*.66f,i*13+7,.30f,.32f,.31f);drawRock(x+2.0f,ground+h*.68f,z-.8f,w*.42f,h*.48f,w*.40f,i*19+3,.36f,.37f,.35f);}
        // Arvores distribuídas pelo mundo, mantendo livre o patio inicial
        for(int i=0;i<420;i++){float radius=24+(i%14)*12;float angle=i*2.3999632f;float x=(float)Math.cos(angle)*radius+(float)Math.sin(i*7.1)*7f,z=-12+(float)Math.sin(angle)*radius+(float)Math.cos(i*5.3)*8f;if(x>-17&&x<17&&z>-25&&z<5)continue;float ground=height(x,z),size=.68f+(i%7)*.19f;float forestTone=(float)(.5+.5*Math.sin(x*.035f+z*.021f));float dryTone=smooth(Math.abs(x)+Math.abs(z)*.30f,55f,145f);float leafR=.075f+dryTone*.12f+forestTone*.025f,leafG=.20f+forestTone*.09f-dryTone*.055f,leafB=.075f+forestTone*.025f;drawCylinder(x,ground+1.0f*size,z,.14f*size,2.0f*size,.25f,.16f,.09f,9);drawRock(x,ground+2.18f*size,z,1.78f*size,2.55f*size,1.62f*size,i*37+21,leafR,leafG,leafB);drawRock(x+.38f*size,ground+2.72f*size,z-.18f*size,1.18f*size,1.62f*size,1.20f*size,i*43+9,leafR+.025f,leafG+.055f,leafB+.02f);}
        // Vegetacao baixa em clareiras e bordas da floresta, com variacao de escala.
        for(int i=0;i<125;i++){
            float radius=27+(i%12)*10,angle=i*2.3999632f+.7f;
            float x=(float)Math.cos(angle)*radius+(float)Math.sin(i*4.7f)*4f;
            float z=-12+(float)Math.sin(angle)*radius+(float)Math.cos(i*3.1f)*5f;
            if(x>-18&&x<18&&z>-26&&z<6)continue;
            float gy=height(x,z),sz=.45f+(i%5)*.13f;
            drawCone(x,gy+sz*.55f,z,sz,sz*1.1f,.10f+(i%3)*.018f,.23f+(i%4)*.018f,.09f);
            if(i%3==0)drawCone(x+sz*.65f,gy+sz*.34f,z-sz*.35f,sz*.58f,sz*.68f,.16f,.29f,.11f);
        }
        // Rochas e afloramentos minerais
        for(int i=0;i<180;i++){float radius=20+(i%13)*12;float angle=i*2.3999632f;float x=(float)Math.cos(angle)*radius+(float)Math.sin(i*17.1)*5f,z=-12+(float)Math.sin(angle)*radius+(float)Math.cos(i*9.4)*6f;if(x>-15&&x<15&&z>-24&&z<3)continue;float ground=height(x,z),sz=1.0f+(i%4)*.55f;drawRock(x,ground+sz*.32f,z,sz*1.8f,sz*.95f,sz*1.5f,i*29+11,.36f,.37f,.32f);if(i%4==0)drawRock(x+.18f,ground+sz*.78f,z-.1f,sz*.85f,sz*.70f,sz*.8f,i*31+5,.43f,.34f,.20f);}
        // Lago lateral
        drawBox(54,-.12f,-34,30,.10f,18,.10f,.36f,.48f);drawBox(54,-.06f,-34,25,.035f,13,.12f,.48f,.59f);
        for(int i=0;i<8;i++){float x=42+i*3.4f;drawBox(x,-.02f,-34+(float)Math.sin(i*.8f)*2.0f,2.7f,.025f,.10f,.48f,.72f,.76f);}
    }
    private void drawExplorationLandmarks(long now){
        // Rio sinuoso em uma depressao lateral, com margens rochosas.
        int segments=150;float[] water=new float[segments*6*3];int k=0;
        for(int i=0;i<segments;i++){
            float z0=-118+i*1.38f,z1=z0+1.38f;
            float x0=riverX(z0),x1=riverX(z1);
            float w0=2.35f+(float)Math.sin(i*.17f)*.25f,w1=2.35f+(float)Math.sin((i+1)*.17f)*.25f;
            float y0=height(x0,z0)+.34f,y1=height(x1,z1)+.34f;
            float[][] tri={{x0-w0,y0,z0},{x0+w0,y0,z0},{x1+w1,y1,z1},{x0-w0,y0,z0},{x1+w1,y1,z1},{x1-w1,y1,z1}};
            for(float[] p:tri)for(float v:p)water[k++]=v;
        }
        drawRaw(water,.10f,.38f,.48f);
        // Margens, seixos e pequenos afloramentos acompanham o curso d'agua.
        for(int i=0;i<46;i++){
            float z=-112+i*4.8f;
            float x=riverX(z);
            float side=(i%2==0?-1f:1f);
            float rx=x+side*(4.0f+(i%3)*.8f),gy=height(rx,z);
            float size=.55f+(i%4)*.22f;
            drawRock(rx,gy+size*.28f,z,size*1.5f,size*.75f,size*1.3f,800+i,.35f,.37f,.34f);
        }
        // Pequenas quedas d'agua no leito: cortinas verticais e espuma animada.
        for(int fall=0;fall<2;fall++){
            float fz=-42+fall*74;
            float fx=riverX(fz);
            float top=height(fx,fz)+.30f;
            float bottom=top-2.25f;
            float phase=now/1000000000f*2.4f+fall*1.7f;
            float shift=(float)Math.sin(phase)*.16f;
            float half=2.05f;
            float[] sheet={
                fx-half,top,fz, fx+half,top,fz, fx+half+shift,bottom,fz+.10f,
                fx-half,top,fz, fx+half+shift,bottom,fz+.10f, fx-half+shift,bottom,fz+.10f
            };
            drawRaw(sheet,.22f,.62f,.70f);
            drawBox(fx+shift*.5f,bottom+.12f,fz+.18f,4.5f,.20f,1.0f,.48f,.72f,.72f);
            for(int spray=0;spray<5;spray++){
                float sx=fx-1.5f+spray*.72f+(float)Math.sin(phase+spray)*.18f;
                float sy=bottom+.30f+(float)Math.abs(Math.sin(phase*1.4f+spray))*.55f;
                drawBox(sx,sy,fz+.34f,.16f,.22f,.12f,.62f,.78f,.80f);
            }
        }
        // Veios minerais expostos: ferro ferruginoso e cobre esverdeado.
        for(int i=0;i<24;i++){
            float angle=i*2.3999632f,radius=48+(i%5)*12;
            float x=(float)Math.cos(angle)*radius,z=-12+(float)Math.sin(angle)*radius;
            if(x>-20&&x<20&&z>-28&&z<8)continue;
            float gy=height(x,z),sz=.7f+(i%4)*.25f;
            drawRock(x,gy+sz*.35f,z,sz*2.0f,sz*.9f,sz*1.5f,1200+i,.42f,.20f,.10f);
            drawRock(x+sz*.65f,gy+sz*.24f,z+sz*.18f,sz*.8f,sz*.65f,sz*.9f,1400+i,.18f,.42f,.34f);
        }
        // Primeira caverna: corredor escavado no relevo, com paredes e teto de rocha.
        // A depressao correspondente e aplicada em height(), permitindo entrar caminhando.
        for(int segment=0;segment<8;segment++){
            float cz=-69.5f+segment*4.4f;
            float floor=height(-58f,cz);
            drawBox(-54.95f,floor+2.05f,cz,.62f,4.1f,4.65f,.29f,.30f,.28f);
            drawBox(-61.05f,floor+2.05f,cz,.62f,4.1f,4.65f,.29f,.30f,.28f);
            drawBox(-58f,floor+4.15f,cz,6.5f,.72f,4.65f,.20f,.22f,.21f);
            if(segment%2==0){
                float glow=.72f+.18f*(float)Math.sin(now/700000000.0+segment);
                drawRock(-60.9f,floor+1.0f,cz,1.0f,1.2f,1.0f,2100+segment,.12f,.42f*glow,.34f);
                drawRock(-55.1f,floor+1.1f,cz+1.0f,.9f,1.0f,.9f,2200+segment,.15f,.35f*glow,.30f);
            }
        }
        // Portal reforcado e trilho de iluminacao na entrada da caverna.
        float entranceY=height(-58f,-74f);
        drawBox(-61.15f,entranceY+2.0f,-74f,.42f,4.2f,.48f,.18f,.20f,.19f);
        drawBox(-54.85f,entranceY+2.0f,-74f,.42f,4.2f,.48f,.18f,.20f,.19f);
        drawBox(-58f,entranceY+4.05f,-74f,6.7f,.48f,.55f,.20f,.22f,.21f);
        drawBox(-58f,entranceY+3.72f,-74f,5.5f,.08f,.10f,.72f,.48f,.16f);
        // Piso interno e vigas transversais para dar escala e leitura ao tunel.
        for(int support=1;support<8;support+=2){
            float sz=-69.5f+support*4.4f;
            float sy=height(-58f,sz);
            drawBox(-58f,sy+3.65f,sz,5.7f,.18f,.20f,.34f,.27f,.19f);
            drawBox(-60.75f,sy+2.0f,sz,.16f,3.5f,.18f,.34f,.27f,.19f);
            drawBox(-55.25f,sy+2.0f,sz,.16f,3.5f,.18f,.34f,.27f,.19f);
        }
        // Veio cristalino maior no fundo, com brilho pulsante.
        float deepGlow=.78f+.22f*(float)Math.sin(now/850000000.0);
        drawRock(-58f,height(-58f,-38f)+1.0f,-38f,1.2f,2.2f,1.1f,2401,.10f,.48f*deepGlow,.42f);
        drawRock(-59.1f,height(-59.1f,-39f)+.65f,-39f,.65f,1.35f,.7f,2402,.12f,.34f*deepGlow,.62f);
        drawRock(-56.9f,height(-56.9f,-39f)+.75f,-39f,.7f,1.5f,.65f,2403,.18f,.52f*deepGlow,.30f);
        drawBox(-58f,height(-58f,-73f)+.10f,-73f,5.2f,.20f,5.5f,.30f,.28f,.24f);
        // Outras entradas permanecem como marcos para futuras cavernas.
        for(int i=1;i<4;i++){
            float x=(i%2==0?-1:1)*(58+i*8),z=-72+i*43,gy=height(x,z);
            drawRock(x-3.2f,gy+3.0f,z,3.4f,6.0f,4.2f,1600+i,.25f,.27f,.26f);
            drawRock(x+3.2f,gy+3.0f,z,3.4f,6.0f,4.2f,1700+i,.25f,.27f,.26f);
            drawRock(x,gy+5.4f,z,8.5f,3.0f,4.5f,1800+i,.28f,.30f,.28f);
            drawBox(x,gy+1.0f,z,3.0f,.08f,2.8f,.035f,.045f,.045f);
        }
    }
    private void drawCone(float x,float y,float z,float radius,float h,float r,float g,float b){
        int sides=9;float[] data=new float[sides*9*3];int k=0;
        for(int i=0;i<sides;i++){double a=i*Math.PI*2/sides,c=(i+1)*Math.PI*2/sides;float x1=x+(float)Math.cos(a)*radius,z1=z+(float)Math.sin(a)*radius,x2=x+(float)Math.cos(c)*radius,z2=z+(float)Math.sin(c)*radius;float[][] tri={{x,y+h*.5f,z},{x1,y-h*.5f,z1},{x2,y-h*.5f,z2}};for(float[] p:tri)for(float q:p)data[k++]=q;}
        drawRaw(data,r,g,b);
    }
    private void drawRock(float x,float y,float z,float sx,float sy,float sz,int seed,float r,float g,float b){
        int sides=11;float[][] ring=new float[3][sides*3];
        float phase=(seed%97)*.071f;
        for(int j=0;j<3;j++)for(int i=0;i<sides;i++){
            double a=i*Math.PI*2/sides+phase;
            float wave=(float)Math.sin(i*2.31f+seed*.17f);
            float jitter=.76f+.20f*((seed*17+i*13+j*7)&15)/15f+.055f*wave;
            float yy=(j==0?-.50f:(j==1?-.10f:.48f))*sy;
            float rad=(j==1?1.0f:(j==0?.70f:.46f))*jitter;
            float asymX=1.0f+.10f*(float)Math.sin(a*2.0+phase);
            float asymZ=1.0f+.12f*(float)Math.cos(a*3.0-phase);
            ring[j][i*3]=x+(float)Math.cos(a)*sx*.5f*rad*asymX;
            ring[j][i*3+1]=y+yy+(j==1?wave*.045f*sy:0f);
            ring[j][i*3+2]=z+(float)Math.sin(a)*sz*.5f*rad*asymZ;
        }
        float[] data=new float[2*sides*18];int k=0;
        for(int j=0;j<2;j++)for(int i=0;i<sides;i++){
            int n=(i+1)%sides;int[] ids={i,n,n+sides,i,n+sides,i+sides};
            for(int id:ids){int rr=id/sides,cc=id%sides;for(int q=0;q<3;q++)data[k++]=ring[rr][cc*3+q];}
        }
        drawRaw(data,r,g,b);
    }
    private void drawRaw(float[] data,float r,float g,float b){ByteBuffer bb=ByteBuffer.allocateDirect(data.length*4).order(ByteOrder.nativeOrder());FloatBuffer fb=bb.asFloatBuffer();fb.put(data).position(0);setMaterial(r,g,b);GLES30.glVertexAttribPointer(0,3,GLES30.GL_FLOAT,false,0,fb);GLES30.glDrawArrays(GLES30.GL_TRIANGLES,0,data.length/3);}
    private void setMaterial(float r,float g,float b){
        GLES30.glUniform4f(colorLoc,r,g,b,1f);
        float max=Math.max(r,Math.max(g,b)),min=Math.min(r,Math.min(g,b));
        float saturation=max<=.001f?0f:(max-min)/max;
        float metallic=(saturation<.20f && max>.16f)?.78f:(saturation<.34f && max>.28f?.42f:.08f);
        float roughness=metallic>.6f?.30f:(metallic>.3f?.43f:.78f);
        GLES30.glUniform1f(metallicLoc,metallic);GLES30.glUniform1f(roughnessLoc,roughness);
    }
    private void drawCylinder(float x,float y,float z,float radius,float height,float r,float g,float b,int sides){
        float[] data=new float[sides*18*3]; int k=0;
        for(int i=0;i<sides;i++){
            double a=i*Math.PI*2/sides, c=(i+1)*Math.PI*2/sides;
            float x1=(float)Math.cos(a)*radius+x,z1=(float)Math.sin(a)*radius+z;
            float x2=(float)Math.cos(c)*radius+x,z2=(float)Math.sin(c)*radius+z;
            float bottom=y-height*.5f, top=y+height*.5f;
            float[][] tri={{x1,bottom,z1},{x2,bottom,z2},{x2,top,z2},{x1,bottom,z1},{x2,top,z2},{x1,top,z1},
                {x,top,z},{x1,top,z1},{x2,top,z2},{x,bottom,z},{x2,bottom,z2},{x1,bottom,z1}};
            for(float[] p:tri)for(float q:p)data[k++]=q;
        }
        ByteBuffer bb=ByteBuffer.allocateDirect(data.length*4).order(ByteOrder.nativeOrder());FloatBuffer fb=bb.asFloatBuffer();fb.put(data).position(0);
        setMaterial(r,g,b);GLES30.glVertexAttribPointer(0,3,GLES30.GL_FLOAT,false,0,fb);GLES30.glDrawArrays(GLES30.GL_TRIANGLES,0,data.length/3);
    }
    private void drawBox(float x,float y,float z,float sx,float sy,float sz,float r,float g,float b){
        // Cubo fechado: 6 faces, 2 triangulos por face, 36 vertices.
        // A geometria anterior tinha vertices incompletos, causando faces torcidas.
        float[] p={
            // frente (-Z)
            -1,-1,-1,  1,-1,-1,  1,1,-1,  -1,-1,-1,  1,1,-1,  -1,1,-1,
            // tras (+Z)
            1,-1,1,  -1,-1,1,  -1,1,1,  1,-1,1,  -1,1,1,  1,1,1,
            // esquerda (-X)
            -1,-1,1,  -1,-1,-1,  -1,1,-1,  -1,-1,1,  -1,1,-1,  -1,1,1,
            // direita (+X)
            1,-1,-1,  1,-1,1,  1,1,1,  1,-1,-1,  1,1,1,  1,1,-1,
            // baixo (-Y)
            -1,-1,1,  1,-1,1,  1,-1,-1,  -1,-1,1,  1,-1,-1,  -1,-1,-1,
            // cima (+Y)
            -1,1,-1,  1,1,-1,  1,1,1,  -1,1,-1,  1,1,1,  -1,1,1
        };
        float[] t=new float[p.length];
        for(int i=0;i<p.length;i+=3){
            t[i]=p[i]*sx*.5f+x;
            t[i+1]=p[i+1]*sy*.5f+y;
            t[i+2]=p[i+2]*sz*.5f+z;
        }
        ByteBuffer bb=ByteBuffer.allocateDirect(t.length*4).order(ByteOrder.nativeOrder());
        FloatBuffer fb=bb.asFloatBuffer();
        fb.put(t).position(0);
        setMaterial(r,g,b);
        GLES30.glVertexAttribPointer(0,3,GLES30.GL_FLOAT,false,0,fb);
        GLES30.glDrawArrays(GLES30.GL_TRIANGLES,0,36);
    }}
