#include "PocketKartsGameMode.h"
#include "PocketKartPawn.h"
#include "PocketKartsTrack.h"
#include "Kismet/GameplayStatics.h"
#include "GameFramework/PlayerController.h"
#include "Engine/World.h"
APocketKartsGameMode::APocketKartsGameMode()
{
    DefaultPawnClass = APocketKartPawn::StaticClass();
}
void APocketKartsGameMode::BeginPlay()
{
    Super::BeginPlay();
    UWorld* World = GetWorld();
    if (!World) return;
    if (World->GetMapName().Contains(TEXT("Entry")) || World->GetMapName().Contains(TEXT("Minimal_Default")))
        World->SpawnActor<APocketKartsTrack>(APocketKartsTrack::StaticClass(), FVector::ZeroVector, FRotator::ZeroRotator);
    APlayerController* PC = UGameplayStatics::GetPlayerController(World, 0);
    APocketKartPawn* Kart = Cast<APocketKartPawn>(UGameplayStatics::GetPlayerPawn(World, 0));
    if (!Kart && PC) {
        Kart = World->SpawnActor<APocketKartPawn>(APocketKartPawn::StaticClass(), FVector(0,0,150), FRotator::ZeroRotator);
        if (Kart) PC->Possess(Kart);
    }
}