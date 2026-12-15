"
I am a made-up row: what it shows before its name, its name and its style, and what it shows after its name.

I am part of an experiment that tests what Spec can draw in the rows of a tree: several icons, icons to click, a checkbox in only some rows, colours and styles. The rows look like those of Calypso's method-group pane, but I do not use Calypso. The experiment and its results are in `docs/spikes/S-2.md`.
"
Class {
	#name : 'ClySpRowSpike',
	#superclass : 'Object',
	#instVars : [
		'name',
		'colorName',
		'styles',
		'icons',
		'extras',
		'children',
		'isHighlighted'
	],
	#category : 'Calypso-Spec-Spike-Tests',
	#package : 'Calypso-Spec-Spike-Tests'
}

{ #category : 'instance creation' }
ClySpRowSpike class >> longRows [
	"As many rows as the groups and the methods of a class with all its inherited methods"

	^ (1 to: 50) collect: [ :group |
		  (self named: 'group ' , group printString)
			  icons: #( protocolPrivate );
			  children: ((1 to: 12) collect: [ :index |
						   (self named: 'method' , (group * 100 + index) printString)
							   icons: (index odd
									    ifTrue: [ #( #( testGreen ) ) ]
									    ifFalse: [ #( #( arrowUp ) #( arrowDown ) ) ]);
							   styles: (index = 3
									    ifTrue: [ #( bold italic ) ]
									    ifFalse: [ #(  ) ]);
							   yourself ]);
			  yourself ]
]

{ #category : 'instance creation' }
ClySpRowSpike class >> named: aString [

	^ self new
		  name: aString;
		  yourself
]

{ #category : 'instance creation' }
ClySpRowSpike class >> sampleRows [
	"In icons and extras, a symbol is an icon, a symbol in an array is a button, and a Boolean is a checkbox"

	^ {
		  ((self named: 'instance side')
			   colorName: #computed;
			   extras: #( hierarchy false );
			   children: {
					   ((self named: 'Object')
						    icons: #( true );
						    yourself).
					   ((self named: 'Point')
						    icons: #( false );
						    yourself) };
			   yourself).
		  ((self named: 'should be implemented')
			   colorName: #problem;
			   yourself).
		  ((self named: 'deprecated')
			   colorName: #computed;
			   styles: #( struckOut );
			   yourself).
		  ((self named: 'private')
			   icons: #( protocolPrivate );
			   yourself).
		  ((self named: 'initialization (highlighted)')
			   icons: #( protocolProtected );
			   isHighlighted: true;
			   yourself).
		  ((self named: '*Extension-Of-Selected-Package')
			   icons: #( protocolExtension );
			   styles: #( bold );
			   yourself).
		  ((self named: '*Extension-Of-Another')
			   icons: #( protocolExtension );
			   colorName: #extension;
			   yourself).
		  ((self named: 'printOn: (both arrows)')
			   icons: #( #( arrowUp ) #( arrowDown ) );
			   yourself).
		  ((self named: 'testFoo (circle)')
			   icons: #( #( testGreen ) );
			   yourself).
		  ((self named: 'AbstractUncommented')
			   icons: #( class );
			   styles: #( italic );
			   extras: #( uncommentedClass );
			   yourself) }
]

{ #category : 'accessing' }
ClySpRowSpike >> children [

	^ children
]

{ #category : 'accessing' }
ClySpRowSpike >> children: anObject [

	children := anObject
]

{ #category : 'accessing' }
ClySpRowSpike >> color [

	^ colorName = #problem
		  ifTrue: [ Color red ]
		  ifFalse: [
			  colorName = #computed
				  ifTrue: [ Color cyan ]
				  ifFalse: [
					  colorName = #extension
						  ifTrue: [ Smalltalk ui theme classExtensionColor ]
						  ifFalse: [ Smalltalk ui theme textColor ] ] ]
]

{ #category : 'accessing' }
ClySpRowSpike >> colorName [

	^ colorName
]

{ #category : 'accessing' }
ClySpRowSpike >> colorName: anObject [

	colorName := anObject
]

{ #category : 'accessing' }
ClySpRowSpike >> extras [

	^ extras
]

{ #category : 'accessing' }
ClySpRowSpike >> extras: anObject [

	extras := anObject
]

{ #category : 'accessing' }
ClySpRowSpike >> icons [

	^ icons
]

{ #category : 'accessing' }
ClySpRowSpike >> icons: anObject [

	icons := anObject
]

{ #category : 'initialization' }
ClySpRowSpike >> initialize [

	super initialize.
	colorName := #normal.
	styles := #(  ).
	icons := #(  ).
	extras := #(  ).
	children := #(  ).
	isHighlighted := false
]

{ #category : 'accessing' }
ClySpRowSpike >> isHighlighted [

	^ isHighlighted
]

{ #category : 'accessing' }
ClySpRowSpike >> isHighlighted: anObject [

	isHighlighted := anObject
]

{ #category : 'testing' }
ClySpRowSpike >> isStyled: aStyle [

	^ styles includes: aStyle
]

{ #category : 'accessing' }
ClySpRowSpike >> name [

	^ name
]

{ #category : 'accessing' }
ClySpRowSpike >> name: anObject [

	name := anObject
]

{ #category : 'accessing' }
ClySpRowSpike >> styles [

	^ styles
]

{ #category : 'accessing' }
ClySpRowSpike >> styles: anObject [

	styles := anObject
]
