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
    private int program, mvpLoc, colorLoc;
    private FloatBuffer vertices;
    private final float[] projection=new float[16], view=new float[16], vp=new float[16], model=new float[16], mvp=new float[16];
    private volatile float inputX,inputY,yaw,pitch;
    private float px=0, pz=4, vx=0, vz=0, last;
    private int vertexCount;
    void setInput(float x,float y,float a,float b){inputX=x;inputY=y;yaw=a;pitch=b;}
    @Override public void onSurfaceCreated(GL10 gl,EGLConfig config){
        GLES30.glClearColor(0.48f,0.61f,0.68f,1f); GLES30.glEnable(GLES30.GL_DEPTH_TEST);
        String vs="#version 300 es\nlayout(location=0) in vec3 p; uniform mat4 uMVP; void main(){gl_Position=uMVP*vec4(p,1.0);}";
        String fs="#version 300 es\nprecision highp float; uniform vec4 uColor; out vec4 c; void main(){c=uColor;}";
        int v=shader(GLES30.GL_VERTEX_SHADER,vs), f=shader(GLES30.GL_FRAGMENT_SHADER,fs); program=GLES30.glCreateProgram(); GLES30.glAttachShader(program,v); GLES30.glAttachShader(program,f); GLES30.glLinkProgram(program);
        mvpLoc=GLES30.glGetUniformLocation(program,"uMVP"); colorLoc=GLES30.glGetUniformLocation(program,"uColor");
        float[] data=buildTerrain(); vertexCount=data.length/3;
        ByteBuffer bb=ByteBuffer.allocateDirect(data.length*4).order(ByteOrder.nativeOrder()); vertices=bb.asFloatBuffer(); vertices.put(data).position(0);
    }
    private int shader(int type,String src){int s=GLES30.glCreateShader(type);GLES30.glShaderSource(s,src);GLES30.glCompileShader(s);return s;}
    private float[] buildTerrain(){int n=50;float[] a=new float[n*n*6*3];int k=0;for(int z=0;z<n-1;z++)for(int x=0;x<n-1;x++){float x0=x-n/2f,x1=x0+1,z0=z-n/2f,z1=z0+1;float h00=height(x0,z0),h10=height(x1,z0),h01=height(x0,z1),h11=height(x1,z1);float[][] q={{x0,h00,z0},{x1,h10,z0},{x0,h01,z1},{x1,h10,z0},{x1,h11,z1},{x0,h01,z1}};for(float[] p:q)for(float t:p)a[k++]=t;}return a;}
    private float height(float x,float z){return (float)(0.22*Math.sin(x*.19)*Math.cos(z*.16)+0.12*Math.sin(z*.31));}
    @Override public void onSurfaceChanged(GL10 gl,int w,int h){GLES30.glViewport(0,0,w,h);Matrix.perspectiveM(projection,0,68f,(float)w/h,.08f,180f);}
    @Override public void onDrawFrame(GL10 gl){
        long now=System.nanoTime();float dt=last==0?0.016f:Math.min(.04f,(now-last)/1e9f);last=now;
        float cy=(float)Math.cos(yaw), sy=(float)Math.sin(yaw);float tx=(inputX*cy-inputY*sy), tz=(inputX*sy+inputY*cy);
        float targetX=tx*4.2f,targetZ=tz*4.2f;float blend=1f-(float)Math.exp(-5.2f*dt);vx+=(targetX-vx)*blend;vz+=(targetZ-vz)*blend;px+=vx*dt;pz+=vz*dt;
        float eyeX=px,eyeY=2.05f,eyeZ=pz;float lookYaw=yaw,lookPitch=Math.max(-.8f,Math.min(.8f,pitch));
        float dx=(float)Math.sin(lookYaw)*(float)Math.cos(lookPitch),dy=(float)Math.sin(lookPitch),dz=-(float)Math.cos(lookYaw)*(float)Math.cos(lookPitch);
        Matrix.setLookAtM(view,0,eyeX,eyeY,eyeZ,eyeX+dx,eyeY+dy,eyeZ+dz,0,1,0);Matrix.multiplyMM(vp,0,projection,0,view,0);
        GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT|GLES30.GL_DEPTH_BUFFER_BIT);GLES30.glUseProgram(program);
        Matrix.setIdentityM(model,0);System.arraycopy(vp,0,mvp,0,16);GLES30.glUniformMatrix4fv(mvpLoc,1,false,mvp,0);GLES30.glUniform4f(colorLoc,.24f,.32f,.23f,1);GLES30.glEnableVertexAttribArray(0);GLES30.glVertexAttribPointer(0,3,GLES30.GL_FLOAT,false,0,vertices);GLES30.glDrawArrays(GLES30.GL_TRIANGLES,0,vertexCount);
        drawBox(0,.08f,-10,20,.16f,12,.20f,.22f,.21f); drawBox(0,.18f,-10,18,.08f,10,.31f,.32f,.29f);
        drawBox(-1,.75f,-6,11,.22f,1.15f,.13f,.15f,.15f); drawBox(-1,.90f,-6,10.7f,.08f,.95f,.55f,.43f,.23f);
        for(int i=0;i<9;i++) drawBox(-6+i*1.25f,.48f,-6,.12f,.62f,1.05f,.24f,.27f,.27f);
        drawBox(-5,1.35f,-10,3.1f,2.5f,3.0f,.27f,.32f,.34f); drawBox(-5,2.72f,-10,2.2f,.22f,2.1f,.47f,.49f,.46f);
        drawBox(-5,.55f,-10,3.5f,.35f,3.4f,.12f,.14f,.15f); drawBox(-5,1.45f,-8.42f,1.2f,.85f,.12f,.77f,.42f,.12f);
        drawBox(1,1.4f,-11,3.2f,2.7f,3.1f,.34f,.29f,.22f); drawBox(1,3.05f,-11,1.15f,.65f,1.15f,.25f,.27f,.27f);
        drawBox(1,4.0f,-11,.72f,1.35f,.72f,.34f,.36f,.36f); drawBox(1,4.72f,-11,.95f,.16f,.95f,.16f,.18f,.18f);
        drawBox(1,1.5f,-9.38f,1.5f,1.0f,.12f,.83f,.48f,.10f);
        drawBox(5,1.55f,-10,2.2f,3.1f,2.2f,.38f,.43f,.43f); drawBox(5,3.2f,-10,2.0f,.25f,2.0f,.53f,.57f,.55f);
        drawBox(5,3.65f,-10,1.55f,.65f,1.55f,.30f,.35f,.36f);
        drawBox(3.8f,2.65f,-8.7f,3.8f,.18f,.18f,.55f,.58f,.55f); drawBox(3.0f,2.35f,-8.7f,.18f,.75f,.18f,.55f,.58f,.55f);
        for(int i=0;i<5;i++){drawBox(-7+i*3.5f,.55f,-14,.18f,1.1f,.18f,.76f,.43f,.10f);drawBox(-7+i*3.5f,1.15f,-14,.32f,.18f,.32f,.85f,.72f,.30f);}
        drawBox(0,1.7f,-20,14,3.4f,5,.25f,.29f,.30f); drawBox(0,3.5f,-20,14,.22f,5,.38f,.40f,.38f);
        for(int i=-5;i<=5;i+=2) drawBox(i,1.8f,-17.42f,.12f,2.9f,.10f,.65f,.67f,.62f);
    }
    private void drawBox(float x,float y,float z,float sx,float sy,float sz,float r,float g,float b){
        float[] p={-1,-1,-1,1,-1,-1,1,1,-1,-1,-1,-1,1,1,-1,-1,1,-1,-1,-1,1,1,-1,1,1,1,1,-1,-1,1,1,1,1,-1,1,1,-1,-1,-1,-1,1,-1,-1,1,1,-1,-1,-1,-1,1,1,-1,1,1,1,-1,-1,-1,1,-1,-1,1,1,-1,-1,-1,1,1,-1,1,1,1,-1,1,-1,-1,-1,-1,1,-1,1,1,1,1,-1,-1,-1,1,1,1,-1,1,1};
        float[] t=new float[p.length];for(int i=0;i<p.length;i+=3){t[i]=p[i]*sx*.5f+x;t[i+1]=p[i+1]*sy*.5f+y;t[i+2]=p[i+2]*sz*.5f+z;}
        ByteBuffer bb=ByteBuffer.allocateDirect(t.length*4).order(ByteOrder.nativeOrder());FloatBuffer fb=bb.asFloatBuffer();fb.put(t).position(0);GLES30.glUniform4f(colorLoc,r,g,b,1);GLES30.glVertexAttribPointer(0,3,GLES30.GL_FLOAT,false,0,fb);GLES30.glDrawArrays(GLES30.GL_TRIANGLES,0,t.length/3);
    }
}