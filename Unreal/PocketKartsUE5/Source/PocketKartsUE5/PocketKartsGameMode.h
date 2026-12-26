#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "PocketKartsGameMode.generated.h"
UCLASS()
class POCKETKARTSUE5_API APocketKartsGameMode : public AGameModeBase
{
    GENERATED_BODY()
public:
    APocketKartsGameMode();
    virtual void BeginPlay() override;
};