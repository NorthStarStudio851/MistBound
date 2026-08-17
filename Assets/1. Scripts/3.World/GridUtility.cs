using UnityEngine;

public static class GridUtility
{
        //Size of one grid in cell in meters
        public const float CellSize = 5f;

        //Here we snap any world position to the  nearest corner of the grid
        public static Vector3 SnapToGrid(Vector3 position)
        {
            float x = Mathf.Round(position.x / CellSize) * CellSize;
            float z = Mathf.Round(position.z / CellSize) * CellSize;

            return new Vector3(x, 0f, z);

        }
}