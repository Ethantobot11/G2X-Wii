package g2x;

import g2x.G2;
import g2x.G2Color;
import g2x.G2Input;


class G2UIButton extends G2Sprite
{
	public var label:G2Text;
	public var onClicked:Void->Void;
	/** Selection highlight for D-pad/keyboard navigation (set by the state). */
	public var focused:Bool = false;

	private var isHovered:Bool = false;
	private var baseColor:G2Color;
	private var hoverColor:G2Color;

	public function new(X:Float, Y:Float, Width:Float, Height:Float, LabelText:String, ?OnClick:Void->Void)
	{
		super(X, Y);
		this.bottom = true;
		makeGraphic(Width, Height, 0xFF444444);
		baseColor = 0xFF444444;
		hoverColor = 0xFFFFD700;
		label = new G2Text(X, Y, LabelText);
		label.alignment = LEFT;
		//label.loadFont("romfs:/assets/fonts/8bitoperator_jve.bcfnt");
		final textScale = Math.max(1, Std.int(Height / 30));
		label.scale.x = textScale;
		label.scale.y = textScale;
		label.updateDimensions();
		label.bottom = this.bottom;
		onClicked = OnClick;
	}

	override public function update():Bool
	{
		label.bottom = this.bottom;
		label.alpha = this.alpha;
		label.color = 0xFFFFFFFF;
		var res = super.update();
		label.x = this.x + (width - label.width) / 2;
		label.y = this.y + (height - label.height) / 2;
		if (!label.isDestroyed)
			label.update();
		var clickedByPointer = false;
		if (focused)
		{
			isHovered = true;
		}
		else if (bottom && G2Input.keyHeld(G2Key.TOUCH))
		{
			var t = G2Input.touch;
			isHovered = (t.px >= x && t.px <= x + width && t.py >= y && t.py <= y + height);
			clickedByPointer = isHovered && G2Input.keyPressed(G2Key.TOUCH);
		}
		else
		{
			isHovered = false;
		}
		// Confirm with A/2 on the selected button, or click a hovered button
		// with A/2 or a fresh pointer touch. A focused button is not clicked
		// by the pointer just becoming valid (e.g. the Wiimote IR acquiring).
		if (!G2.mirrorPass && ((isHovered && G2Input.keyPressed(G2Key.A)) || clickedByPointer))
		{
			if (onClicked != null)
				onClicked();
		}
		color = isHovered ? hoverColor : baseColor;
		return res;
	}
}
