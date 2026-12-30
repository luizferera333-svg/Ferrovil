using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

public static class GenerateFerrovaleScene
{
    [MenuItem("Ferrovale/Generate Starter Scene")]
    public static void Generate()
    {
        var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
        var root=new GameObject("Ferrovale Runtime");
        root.AddComponent<FerrovaleBootstrap>();
        var camera=new GameObject("Camera Preview").AddComponent<Camera>();
        camera.transform.position=new Vector3(0,8,-12);
        camera.transform.rotation=Quaternion.Euler(20,0,0);
        var light=new GameObject("Preview Sun").AddComponent<Light>();
        light.type=LightType.Directional;
        light.transform.rotation=Quaternion.Euler(50,-30,0);
        const string path="Assets/Scenes/Ferrovale.unity";
        EditorSceneManager.SaveScene(scene,path);
        EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(path,true)};
        AssetDatabase.SaveAssets();
        Debug.Log("Ferrovale starter scene generated.");
    }

    public static void PrepareForBuild()
    {
        Generate();
    }
}
