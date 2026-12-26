#include "PocketKartsTrack.h"
#include "Components/StaticMeshComponent.h"
#include "Components/SceneComponent.h"
#include "UObject/ConstructorHelpers.h"
#include "Engine/StaticMesh.h"
APocketKartsTrack::APocketKartsTrack()
{
    PrimaryActorTick.bCanEverTick = false;
    RootComponent = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
    static ConstructorHelpers::FObjectFinder<UStaticMesh> Cube(TEXT("/Engine/BasicShapes/Cube.Cube"));
    if (!Cube.Succeeded()) return;
    auto AddBlock = [&](FName Name, FVector Pos, FVector Scale) {
        UStaticMeshComponent* Piece = CreateDefaultSubobject<UStaticMeshComponent>(Name);
        Piece->SetupAttachment(RootComponent);
        Piece->SetStaticMesh(Cube.Object);
        Piece->SetRelativeLocation(Pos);
        Piece->SetRelativeScale3D(Scale);
        Piece->SetCollisionProfileName(TEXT("BlockAll"));
        TrackPieces.Add(Piece);
    };
    AddBlock(TEXT("TrackNorth"), FVector(0,1550,-35), FVector(36,5,1));
    AddBlock(TEXT("TrackSouth"), FVector(0,-1550,-35), FVector(36,5,1));
    AddBlock(TEXT("TrackEast"), FVector(1850,0,-35), FVector(5,26,1));
    AddBlock(TEXT("TrackWest"), FVector(-1850,0,-35), FVector(5,26,1));
    AddBlock(TEXT("TrackCenter"), FVector(0,0,-95), FVector(7,7,1));
    AddBlock(TEXT("BarrierN"), FVector(0,1810,35), FVector(36,.35f,1));
    AddBlock(TEXT("BarrierS"), FVector(0,-1810,35), FVector(36,.35f,1));
    AddBlock(TEXT("BarrierE"), FVector(2110,0,35), FVector(.35f,26,1));
    AddBlock(TEXT("BarrierW"), FVector(-2110,0,35), FVector(.35f,26,1));
}