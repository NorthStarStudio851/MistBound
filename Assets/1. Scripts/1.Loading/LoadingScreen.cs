using System.Collections;
using UnityEngine;
using UnityEngine.UI;
using UnityEngine.SceneManagement;
using TMPro;

public class LoadingScreen : MonoBehaviour
{
    //Here we write the slots of assigned objects
    public Image fill;
    public RectTransform tip;
    public TextMeshProUGUI percentText;
    public TextMeshProUGUI label;

    //Here we write what scene the screen needs to load
    public string sceneToLoad = "01_Base";
    public float minimumTime  = 2f;

    void Start()
    {
        StartCoroutine(LoadScene());
    }

    IEnumerator LoadScene()
    {
            AsyncOperation op = SceneManager.LoadSceneAsync(sceneToLoad);
            op.allowSceneActivation = false;

            float timer = 0f;

            while (!op.isDone)
        {
                timer += Time.deltaTime;

                //Two progresses : loading and minimum time.
                float loadProgress = Mathf.Clamp01(op.progress / 0.9f);
                float timeProgress = Mathf.Clamp01(timer / minimumTime);
                float progress     = Mathf.Min(loadProgress, timeProgress);

                fill.fillAmount = progress;
                percentText.text= Mathf.RoundToInt(progress * 100f) + "%";

                //Here we make the bar acting like loading
                tip.anchoredPosition = new Vector2(fill.rectTransform.rect.width * progress, 0f);

                //Moving dots : between 1 and 3 , 2 dots/second
                int dots = 1 + Mathf.FloorToInt(Time.time * 2f) % 3;
                label.text = "Loading" + new string('.' , dots);

                if(progress >=1f)
                {
                    op.allowSceneActivation = true;
                } 

                yield return null;
        }
    }
}