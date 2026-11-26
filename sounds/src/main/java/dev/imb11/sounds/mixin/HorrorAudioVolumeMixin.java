package dev.imb11.sounds.mixin;

import dev.imb11.sounds.config.ModConfig;
import dev.imb11.sounds.config.SoundsConfig;
import net.minecraft.client.resources.sounds.AbstractSoundInstance;
import net.minecraft.client.resources.sounds.SoundInstance;
import net.minecraft.resources.Identifier;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/** Controls sound volume by sound-event identity; does not alter other mods' sound categories. */
@Mixin(AbstractSoundInstance.class)
public abstract class HorrorAudioVolumeMixin {
    @Inject(method = "getVolume", at = @At("RETURN"), cancellable = true)
    private void horror$volume(CallbackInfoReturnable<Float> cir) {
        ModConfig config;
        try { config = SoundsConfig.get(ModConfig.class); }
        catch (RuntimeException ex) { return; } // Config not loaded yet
        Identifier id = ((SoundInstance)(Object)this).getIdentifier();
        if (id == null) return;
        String path = id.getPath();
        float scale = 1.0f;
        if (id.getNamespace().equals("minecraft")) {
            if (path.startsWith("ambient.cave")) scale = config.horrorCaveVolume;
            else if (path.startsWith("ambient.underwater")) scale = config.horrorUnderwaterVolume;
        } else if (id.getNamespace().equals("sounds")) {
            if (path.startsWith("item.sword.swoosh")) scale = config.horrorSwordVolume;
            else if (path.startsWith("block.")) scale = config.horrorBlockVolume;
            else if (path.startsWith("item.") || path.startsWith("ui.") || path.startsWith("world.")) scale = config.horrorItemVolume;
        }
        if (scale != 1.0f) cir.setReturnValue(cir.getReturnValueF() * scale);
    }
}
