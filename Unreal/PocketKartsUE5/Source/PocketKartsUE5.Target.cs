using UnrealBuildTool;
public class PocketKartsUE5Target : TargetRules
{
    public PocketKartsUE5Target(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Game;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        ExtraModuleNames.Add("PocketKartsUE5");
    }
}