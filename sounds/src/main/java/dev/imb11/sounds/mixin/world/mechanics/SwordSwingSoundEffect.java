package dev.imb11.sounds.mixin.world.mechanics;

import dev.imb11.sounds.config.SoundsConfig;
import dev.imb11.sounds.config.WorldSoundsConfig;
import net.minecraft.client.Minecraft;
import net.minecraft.client.player.LocalPlayer;
import net.minecraft.tags.ItemTags;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.entity.LivingEntity;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.component.SwingAnimation;
import net.minecraft.world.phys.HitResult;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Unique;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/** Minecraft 26.3: play original Sounds swoosh for weapons/tools swung into empty air. */
@Mixin(LivingEntity.class)
public abstract class SwordSwingSoundEffect {
    @Unique private static long sounds$lastAirSwingMillis = 0L;
    @Unique private static final long sounds$airSwingCooldownMillis = 230L;

    // 26.3 signature: boolean swing(InteractionHand, SwingAnimation, boolean)
    // The old 26.2 signature swing(InteractionHand, boolean) no longer exists.
    @Inject(
        method = "swing(Lnet/minecraft/world/InteractionHand;Lnet/minecraft/world/item/component/SwingAnimation;Z)Z",
        at = @At("HEAD")
    )
    private void sounds$playAirToolSwing(InteractionHand hand, SwingAnimation animation,
                                        boolean sendToSwingingEntity,
                                        CallbackInfoReturnable<Boolean> cir) {
        LivingEntity entity = (LivingEntity) (Object) this;
        if (!(entity instanceof LocalPlayer)) return;
        Minecraft minecraft = Minecraft.getInstance();
        if (minecraft.player != entity || minecraft.level == null) return;
        if (minecraft.hitResult == null || minecraft.hitResult.getType() != HitResult.Type.MISS) return;

        ItemStack stack = entity.getItemInHand(hand);
        if (!(stack.is(ItemTags.SWORDS) || stack.is(ItemTags.AXES)
                || stack.is(ItemTags.PICKAXES) || stack.is(ItemTags.SHOVELS)
                || stack.is(ItemTags.HOES))) return;

        long now = System.currentTimeMillis();
        if (now - sounds$lastAirSwingMillis < sounds$airSwingCooldownMillis) return;
        sounds$lastAirSwingMillis = now;
        // Reuse the Sounds 2.6 original swoosh event and its existing World Sounds config.
        SoundsConfig.get(WorldSoundsConfig.class).swordSwooshSoundEffect.playSound();
    }
}
