#include "PocketKartPawn.h"
#include "Components/BoxComponent.h"
#include "Components/StaticMeshComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "Camera/CameraComponent.h"
#include "UObject/ConstructorHelpers.h"
#include "Engine/StaticMesh.h"
APocketKartPawn::APocketKartPawn()
{
    PrimaryActorTick.bCanEverTick = true;
    static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeMesh(TEXT("/Engine/BasicShapes/Cube.Cube"));
    static ConstructorHelpers::FObjectFinder<UStaticMesh> CylinderMesh(TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
    PhysicsBody = CreateDefaultSubobject<UBoxComponent>(TEXT("PhysicsBody"));
    SetRootComponent(PhysicsBody);
    PhysicsBody->SetBoxExtent(FVector(105.f, 62.f, 28.f));
    PhysicsBody->SetSimulatePhysics(true);
    PhysicsBody->SetLinearDamping(0.28f);
    PhysicsBody->SetAngularDamping(2.8f);
    PhysicsBody->SetMassOverrideInKg(NAME_None, 185.f);
    PhysicsBody->SetCollisionProfileName(TEXT("PhysicsActor"));
    auto MakePart = [&](const TCHAR* Name, FVector Location, FVector Scale) {
        UStaticMeshComponent* Part = CreateDefaultSubobject<UStaticMeshComponent>(FName(Name));
        Part->SetupAttachment(PhysicsBody);
        if (CubeMesh.Succeeded()) Part->SetStaticMesh(CubeMesh.Object);
        Part->SetRelativeLocation(Location);
        Part->SetRelativeScale3D(Scale);
        Part->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Part->SetCastShadow(true);
        return Part;
    };
    Chassis = MakePart(TEXT("CandyBody"), FVector(0,0,32), FVector(1.75f,1.05f,.38f));
    Nose = MakePart(TEXT("FrontNose"), FVector(105,0,27), FVector(.8f,.55f,.22f));
    Spoiler = MakePart(TEXT("RearWing"), FVector(-105,0,64), FVector(.22f,1.0f,.08f));
    for (int32 Side : {-1, 1}) for (int32 End : {-1, 1}) {
        UStaticMeshComponent* Wheel = CreateDefaultSubobject<UStaticMeshComponent>(*FString::Printf(TEXT("Wheel_%d_%d"), Side, End));
        Wheel->SetupAttachment(PhysicsBody);
        if (CylinderMesh.Succeeded()) Wheel->SetStaticMesh(CylinderMesh.Object);
        Wheel->SetRelativeLocation(FVector(End*66.f, Side*65.f, 0.f));
        Wheel->SetRelativeRotation(FRotator(90.f,0.f,0.f));
        Wheel->SetRelativeScale3D(FVector(.34f,.18f,.34f));
        Wheel->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Wheels.Add(Wheel);
    }
    CameraBoom = CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));
    CameraBoom->SetupAttachment(PhysicsBody);
    CameraBoom->TargetArmLength = 620.f;
    CameraBoom->SetRelativeLocation(FVector(-30.f,0.f,190.f));
    CameraBoom->SetRelativeRotation(FRotator(-13.f,0.f,0.f));
    CameraBoom->bEnableCameraLag = true;
    CameraBoom->CameraLagSpeed = 5.f;
    FollowCamera = CreateDefaultSubobject<UCameraComponent>(TEXT("FollowCamera"));
    FollowCamera->SetupAttachment(CameraBoom);
}
void APocketKartPawn::BeginPlay() { Super::BeginPlay(); }
void APocketKartPawn::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    if (!PhysicsBody || !PhysicsBody->IsSimulatingPhysics()) return;
    const FVector Velocity = PhysicsBody->GetPhysicsLinearVelocity();
    SpeedKmh = Velocity.Size() * 0.036f;
    const FVector Forward = GetActorForwardVector();
    const float DriveScale = SpeedKmh > 105.f && Throttle > 0.f ? .35f : 1.f;
    PhysicsBody->AddForce(Forward * Throttle * MaxDriveForce * DriveScale);
    const FVector Right = GetActorRightVector();
    const float Lateral = FVector::DotProduct(Velocity, Right);
    PhysicsBody->AddForce(-Right * Lateral * (Handbrake > .5f ? 1800.f : 5200.f));
    const float SpeedFactor = FMath::Clamp(Velocity.Size()/950.f, .18f, 1.f);
    PhysicsBody->AddTorqueInRadians(FVector(0,0,Steering * MaxSteerTorque * SpeedFactor));
    PhysicsBody->SetLinearDamping(Handbrake > .5f ? 1.8f : .28f);
    for (UStaticMeshComponent* Wheel : Wheels)
        if (Wheel) Wheel->AddLocalRotation(FRotator(0.f, SpeedKmh * DeltaSeconds * 1.8f, 0.f));
}
void APocketKartPawn::SetupPlayerInputComponent(UInputComponent* Input)
{
    Super::SetupPlayerInputComponent(Input);
    Input->BindAxis(TEXT("Throttle"), this, &APocketKartPawn::SetThrottle);
    Input->BindAxis(TEXT("Steering"), this, &APocketKartPawn::SetSteering);
    Input->BindAxis(TEXT("Handbrake"), this, &APocketKartPawn::SetHandbrake);
}