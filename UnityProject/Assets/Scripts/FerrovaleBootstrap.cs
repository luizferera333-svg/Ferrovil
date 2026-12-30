using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.UI;

public class FerrovaleBootstrap : MonoBehaviour
{
    [Header("World")]
    public int terrainSize = 180;
    public float terrainHeight = 7f;
    public Material groundMaterial;
    public Material rockMaterial;
    public Material machineMaterial;

    private Transform player;
    private Camera playerCamera;
    private float yaw;
    private float pitch;
    private Vector2 moveInput;
    private Vector2 lookInput;
    private bool buildMode;
    private CharacterController controller;

    void Start()
    {
        Application.targetFrameRate = 60;
        QualitySettings.vSyncCount = 0;
        RenderSettings.ambientMode = AmbientMode.Flat;
        RenderSettings.ambientLight = new Color(.48f, .52f, .58f);
        RenderSettings.fog = true;
        RenderSettings.fogColor = new Color(.57f, .64f, .69f);
        RenderSettings.fogDensity = .0025f;

        CreateMaterials();
        CreateWorld();
        CreatePlayer();
        CreateTouchHud();
        CreateStarterFactory();
    }

    void Update()
    {
        ReadControls();
        if (controller == null) return;
        Vector3 direction = player.forward * moveInput.y + player.right * moveInput.x;
        controller.SimpleMove(direction.normalized * 5.2f);
        player.rotation = Quaternion.Euler(0, yaw, 0);
        playerCamera.transform.localRotation = Quaternion.Euler(pitch, 0, 0);
        if (Input.GetKeyDown(KeyCode.B)) ToggleBuildMode();
        if (Input.GetMouseButtonDown(0) && buildMode) PlaceConveyor();
    }

    void CreateMaterials()
    {
        groundMaterial = MakeMaterial(new Color(.24f,.29f,.21f));
        rockMaterial = MakeMaterial(new Color(.32f,.34f,.35f));
        machineMaterial = MakeMaterial(new Color(.92f,.36f,.08f), .55f, .35f);
    }

    Material MakeMaterial(Color color, float metallic = 0, float smoothness = .25f)
    {
        Shader shader = Shader.Find("Universal Render Pipeline/Lit");
        if (shader == null) shader = Shader.Find("Standard");
        Material material = new Material(shader);
        material.color = color;
        if (material.HasProperty("_Metallic")) material.SetFloat("_Metallic", metallic);
        if (material.HasProperty("_Smoothness")) material.SetFloat("_Smoothness", smoothness);
        return material;
    }

    void CreateWorld()
    {
        var terrain = new GameObject("Terreno - Vale Industrial");
        var mesh = new Mesh();
        int resolution = 100;
        Vector3[] vertices = new Vector3[(resolution+1)*(resolution+1)];
        int[] triangles = new int[resolution*resolution*6];
        for (int z=0; z<=resolution; z++)
        for (int x=0; x<=resolution; x++)
        {
            float wx = (float)x/resolution*terrainSize-terrainSize*.5f;
            float wz = (float)z/resolution*terrainSize-terrainSize*.5f;
            float h = Mathf.PerlinNoise(x*.045f,z*.045f)*terrainHeight;
            h += Mathf.PerlinNoise(x*.012f+20,z*.012f+20)*terrainHeight*.8f;
            vertices[z*(resolution+1)+x] = new Vector3(wx,h,wz);
        }
        int t=0;
        for(int z=0;z<resolution;z++)
        for(int x=0;x<resolution;x++)
        {
            int i=z*(resolution+1)+x;
            triangles[t++]=i; triangles[t++]=i+resolution+1; triangles[t++]=i+1;
            triangles[t++]=i+1; triangles[t++]=i+resolution+1; triangles[t++]=i+resolution+2;
        }
        mesh.vertices=vertices; mesh.triangles=triangles; mesh.RecalculateNormals();
        terrain.AddComponent<MeshFilter>().sharedMesh=mesh;
        terrain.AddComponent<MeshRenderer>().sharedMaterial=groundMaterial;
        terrain.AddComponent<MeshCollider>().sharedMesh=mesh;

        var sun = new GameObject("Sol").AddComponent<Light>();
        sun.type=LightType.Directional; sun.intensity=1.15f;
        sun.transform.rotation=Quaternion.Euler(48,-32,0);
        for(int i=0;i<85;i++)
        {
            float x=Random.Range(-82,82), z=Random.Range(-82,82);
            if(Mathf.Abs(x)<16 && Mathf.Abs(z)<16) continue;
            float s=Random.Range(1.2f,3.4f);
            var rock=GameObject.CreatePrimitive(PrimitiveType.Sphere);
            rock.name="Rocha de minério";
            rock.transform.position=new Vector3(x,2,z);
            rock.transform.localScale=new Vector3(s,s*.65f,s*.9f);
            rock.GetComponent<Renderer>().sharedMaterial=rockMaterial;
            rock.transform.SetParent(terrain.transform);
        }
    }

    void CreatePlayer()
    {
        var go=new GameObject("Jogador");
        go.transform.position=new Vector3(0,15,-8);
        controller=go.AddComponent<CharacterController>();
        controller.height=1.8f; controller.radius=.32f; controller.center=new Vector3(0,.9f,0);
        player=go.transform;
        var cam=new GameObject("Camera primeira pessoa").AddComponent<Camera>();
        cam.transform.SetParent(player); cam.transform.localPosition=new Vector3(0,1.58f,0);
        cam.nearClipPlane=.08f; cam.fieldOfView=78; playerCamera=cam;
        go.AddComponent<AudioListener>();
    }

    void CreateStarterFactory()
    {
        CreateMachine(new Vector3(4,3,4),"Mineradora Mk.1");
        CreateMachine(new Vector3(10,3,4),"Fundição");
        var belt=GameObject.CreatePrimitive(PrimitiveType.Cube);
        belt.name="Esteira transportadora";
        belt.transform.position=new Vector3(7,2.4f,4);
        belt.transform.localScale=new Vector3(5,.35f,1.2f);
        belt.GetComponent<Renderer>().sharedMaterial=MakeMaterial(new Color(.12f,.14f,.16f),.7f,.65f);
    }

    void CreateMachine(Vector3 position,string label)
    {
        var root=new GameObject(label); root.transform.position=position;
        var body=GameObject.CreatePrimitive(PrimitiveType.Cube);
        body.transform.SetParent(root.transform,false); body.transform.localPosition=Vector3.up;
        body.transform.localScale=new Vector3(2,2,2);
        body.GetComponent<Renderer>().sharedMaterial=machineMaterial;
        var chimney=GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        chimney.transform.SetParent(root.transform,false); chimney.transform.localPosition=new Vector3(.55f,2.5f,0);
        chimney.transform.localScale=new Vector3(.35f,1.2f,.35f);
        chimney.GetComponent<Renderer>().sharedMaterial=rockMaterial;
    }

    void CreateTouchHud()
    {
        var canvasGo=new GameObject("Interface Touch",typeof(Canvas),typeof(CanvasScaler),typeof(GraphicRaycaster));
        var canvas=canvasGo.GetComponent<Canvas>(); canvas.renderMode=RenderMode.ScreenSpaceOverlay;
        canvasGo.GetComponent<CanvasScaler>().uiScaleMode=CanvasScaler.ScaleMode.ScaleWithScreenSize;
        var panel= new GameObject("Ajuda",typeof(RectTransform),typeof(Text));
        panel.transform.SetParent(canvasGo.transform,false);
        var txt=panel.GetComponent<Text>(); txt.font=Resources.GetBuiltinResource<Font>("Arial.ttf");
        txt.text="FERROVALE  |  Explore e construa\nArraste a esquerda para andar • direita para olhar\nB: modo construção";
        txt.fontSize=20; txt.color=Color.white; txt.alignment=TextAnchor.UpperLeft;
        var rt=panel.GetComponent<RectTransform>(); rt.anchorMin=new Vector2(0,1);rt.anchorMax=new Vector2(1,1);
        rt.pivot=new Vector2(.5f,1);rt.anchoredPosition=new Vector2(0,-12);rt.sizeDelta=new Vector2(-30,90);
    }

    void ReadControls()
    {
        moveInput=new Vector2(Input.GetAxisRaw("Horizontal"),Input.GetAxisRaw("Vertical"));
        lookInput=Vector2.zero;
        if(Input.touchCount>0)
        {
            foreach(Touch touch in Input.touches)
            {
                if(touch.position.x<Screen.width*.48f)
                    moveInput=new Vector2((touch.position.x-Screen.width*.22f)/(Screen.width*.18f),(touch.position.y-Screen.height*.5f)/(Screen.height*.25f));
                else if(touch.phase==TouchPhase.Moved)
                    lookInput+=touch.deltaPosition;
            }
            yaw+=lookInput.x*.12f; pitch=Mathf.Clamp(pitch-lookInput.y*.12f,-80,80);
        }
        else if(Input.GetMouseButton(1))
        {
            yaw+=Input.GetAxis("Mouse X")*2.5f; pitch=Mathf.Clamp(pitch-Input.GetAxis("Mouse Y")*2.5f,-80,80);
        }
    }

    void ToggleBuildMode(){buildMode=!buildMode;}
    void PlaceConveyor()
    {
        Vector3 p=player.position+player.forward*4; p.y=2;
        var belt=GameObject.CreatePrimitive(PrimitiveType.Cube);
        belt.name="Esteira construída"; belt.transform.position=p;
        belt.transform.localScale=new Vector3(3,.35f,1);
        belt.GetComponent<Renderer>().sharedMaterial=MakeMaterial(new Color(.12f,.14f,.16f),.7f,.6f);
    }
}
