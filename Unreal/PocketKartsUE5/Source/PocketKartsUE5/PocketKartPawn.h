#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Pawn.h"
#include "PocketKartPawn.generated.h"
class UBoxComponent;
class UStaticMeshComponent;
class USpringArmComponent;
class UCameraComponent;
UCLASS()
class POCKETKARTSUE5_API APocketKartPawn : public APawn
{
    GENERATED_BODY()
public:
    APocketKartPawn();
    virtual void Tick(float DeltaSeconds) override;
    virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;
    void SetThrottle(float Value) { Throttle = Value; }
    void SetSteering(float Value) { Steering = Value; }
    void SetHandbrake(float Value) { Handbrake = Value; }
protected:
    virtual void BeginPlay() override;
private:
    UPROPERTY(VisibleAnywhere) UBoxComponent* PhysicsBody;
    UPROPERTY(VisibleAnywhere) UStaticMeshComponent* Chassis;
    UPROPERTY(VisibleAnywhere) UStaticMeshComponent* Nose;
    UPROPERTY(VisibleAnywhere) UStaticMeshComponent* Spoiler;
    UPROPERTY(VisibleAnywhere) USpringArmComponent* CameraBoom;
    UPROPERTY(VisibleAnywhere) UCameraComponent* FollowCamera;
    UPROPERTY(VisibleAnywhere) TArray<UStaticMeshComponent*> Wheels;
    float Throttle = 0.f;
    float Steering = 0.f;
    float Handbrake = 0.f;
    float SpeedKmh = 0.f;
    float MaxDriveForce = 145000.f;
    float MaxSteerTorque = 7800000.f;
};