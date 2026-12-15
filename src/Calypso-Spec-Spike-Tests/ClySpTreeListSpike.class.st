"
I show made-up rows in a tree list (`SpTreeListViewPresenter`), where each row is a small presenter.

I am part of an experiment that tests what Spec can draw in the rows of a tree: several icons, icons to click, a checkbox in only some rows, colours and styles. The rows look like those of Calypso's method-group pane, but I do not use Calypso. The experiment and its results are in `docs/spikes/S-2.md`.

```
ClySpTreeListSpike example
```
"
Class {
	#name : 'ClySpTreeListSpike',
	#superclass : 'SpPresenter',
	#instVars : [
		'tree',
		'log'
	],
	#category : 'Calypso-Spec-Spike-Tests',
	#package : 'Calypso-Spec-Spike-Tests'
}

{ #category : 'examples' }
ClySpTreeListSpike class >> example [
	<example>

	^ self new
		  rows: ClySpRowSpike sampleRows;
		  open
]

{ #category : 'private' }
ClySpTreeListSpike >> buttonFor: anIconName of: row in: rowPresenter [

	^ rowPresenter newButton
		  icon: (self iconNamed: anIconName);
		  help: 'Show the other methods';
		  action: [ log add: row name -> anIconName ];
		  addStyle: 'compact';
		  yourself
]

{ #category : 'private' }
ClySpTreeListSpike >> clickableImageFor: anIconName of: row in: rowPresenter [

	| image |
	image := rowPresenter newImage
		         image: (self iconNamed: anIconName);
		         help: 'Run the tests';
		         yourself.
	image eventHandler whenMouseUpDo: [ :event | log add: row name -> anIconName ].
	^ image
]

{ #category : 'initialization' }
ClySpTreeListSpike >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: tree;
		  yourself
]

{ #category : 'initialization' }
ClySpTreeListSpike >> initializePresenters [

	log := OrderedCollection new.
	tree := self newTreeListView
		        children: [ :row | row children ];
		        setup: [ :list | list newPresenter ];
		        bind: [ :rowPresenter :row | self show: row in: rowPresenter ];
		        yourself
]

{ #category : 'initialization' }
ClySpTreeListSpike >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Spike: SpTreeListViewPresenter';
		initialExtent: 420 @ 420
]

{ #category : 'private' }
ClySpTreeListSpike >> labelFor: row in: rowPresenter [

	^ rowPresenter newLabel
		  label: row name;
		  displayColor: [ :text | row color ];
		  displayBold: [ :text | row isStyled: #bold ];
		  displayItalic: [ :text | row isStyled: #italic ];
		  displayStrikethrough: [ :text | row isStyled: #struckOut ];
		  yourself
]

{ #category : 'accessing' }
ClySpTreeListSpike >> log [

	^ log
]

{ #category : 'private' }
ClySpTreeListSpike >> partFor: aSpec of: row in: rowPresenter [

	(aSpec isKindOf: Boolean) ifTrue: [
		^ rowPresenter newCheckBox
			  addStyle: 'compact';
			  state: aSpec;
			  whenChangedDo: [ :isChecked | log add: row name -> isChecked ];
			  yourself ].
	aSpec = #spinner ifTrue: [
		^ rowPresenter newSpinner
			  addStyle: 'iconSize';
			  yourself ].
	aSpec isSymbol ifTrue: [
		^ rowPresenter newImage
			  image: (self iconNamed: aSpec);
			  yourself ].
	^ self clickableImageFor: aSpec first of: row in: rowPresenter
]

{ #category : 'accessing' }
ClySpTreeListSpike >> rows: rows [

	tree roots: rows
]

{ #category : 'private' }
ClySpTreeListSpike >> show: row in: rowPresenter [

	| layout label |
	layout := SpBoxLayout newLeftToRight
		          spacing: 4;
		          vAlignCenter;
		          yourself.
	row icons do: [ :each | layout add: (self partFor: each of: row in: rowPresenter) expand: false ].
	label := self labelFor: row in: rowPresenter.
	(row isStyled: #smaller) ifTrue: [ label addStyle: 'smaller' ].
	layout add: label expand: false.
	row extras do: [ :each | layout add: (self partFor: each of: row in: rowPresenter) expand: false ].
	rowPresenter layout: layout.
	row isHighlighted ifTrue: [ rowPresenter addStyle: 'highlighted' ]
]

{ #category : 'accessing' }
ClySpTreeListSpike >> tree [

	^ tree
]
