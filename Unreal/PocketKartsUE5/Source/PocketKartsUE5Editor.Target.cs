using UnrealBuildTool;
public class PocketKartsUE5EditorTarget : TargetRules
{
    public PocketKartsUE5EditorTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        ExtraModuleNames.Add("PocketKartsUE5");
    }
}