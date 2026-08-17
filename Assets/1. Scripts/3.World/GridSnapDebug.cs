using UnityEngine;
using UnityEngine.InputSystem;

public class GridSnapDebug : MonoBehaviour
{
    [Header("Interaction")]
    public Camera cam;
    public LayerMask groundMask = ~0;

    Vector3 snappedPoint;
    bool hasPoint;

    void Update()
    {
        Vector2 mousePos = Mouse.current.position.ReadValue();
        Ray ray = cam.ScreenPointToRay(mousePos);

        //Here we check what the mouse ray hits on the ground
        if(Physics.Raycast(ray,out RaycastHit hit, 500f, groundMask))
        {
            snappedPoint = GridUtility.SnapToGrid(hit.point);
            hasPoint = true;
        }
    }

    void OnDrawGizmos()

    {
        if(!hasPoint) return;

        Gizmos.color = Color.yellow;
        Gizmos.DrawWireCube(snappedPoint + Vector3.up * 0.05f, new Vector3(GridUtility.CellSize, 0.1f, GridUtility.CellSize));
    }
}