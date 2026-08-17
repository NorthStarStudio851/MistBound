using UnityEngine;
using UnityEngine.InputSystem;

[RequireComponent(typeof(CharacterController))]
public class PlayerMovement : MonoBehaviour
{
    
    [Header("Interaction")]
    public float speed = 3.5f;
    public float rotationSpeed = 720f;
    public float gravity = -20f;

    [Header("Leads")]
    public Transform cameraTransform;

    [HideInInspector] public float speedMultiplier = 1f;

    CharacterController controller;
    Vector2 moveInput;
    float verticalVelocity;

    void Awake()
    {
        controller = GetComponent<CharacterController>();
    }

        //This is going to be called by PlayerInput
        public void OnMove(InputValue value)
        {
            moveInput = value.Get<Vector2>();
        }

        void Update()
        {
            Vector3 direction = GetMoveDirection();
            RotateTowards(direction);
            ApplyMovement(direction);
        }

        //This translate the joystick in the camera direction, not the world
        Vector3 GetMoveDirection()
        {
            Vector3 forward =cameraTransform.forward;
            Vector3 right = cameraTransform.right;

            //Camera position. We need it to look to the ground
            forward.y = 0f;
            right.y =  0f;
            forward.Normalize();
            right.Normalize();

            return forward *moveInput.y +right *moveInput.x;
        }

        //Rotation. When you fight with the enemy you look to the enemy, not to the walk
        void RotateTowards(Vector3 direction)
        {
            if(direction.sqrMagnitude < 0.01f) return;

            Quaternion target = Quaternion.LookRotation(direction);
            transform.rotation = Quaternion.RotateTowards(transform.rotation, target, rotationSpeed * Time.deltaTime);
        }
        
         //Here is the only place in the project where the player is moving
            void ApplyMovement(Vector3 direction)
            {
                if (controller.isGrounded && verticalVelocity < 0f)
                verticalVelocity = -2f;

                verticalVelocity += gravity * Time.deltaTime;

                Vector3 velocity = direction *speed *speedMultiplier;
                velocity.y =verticalVelocity;

                controller.Move(velocity * Time.deltaTime);
            }
}
