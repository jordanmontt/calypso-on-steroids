"
I show made-up rows in a tree table (`SpTreeTablePresenter`), where each part of a row is a column.

I am part of an experiment that tests what Spec can draw in the rows of a tree: several icons, icons to click, a checkbox in only some rows, colours and styles. The rows look like those of Calypso's method-group pane, but I do not use Calypso. The experiment and its results are in `docs/spikes/S-2.md`.

```
ClySpTreeTableSpike example
```
"
Class {
	#name : 'ClySpTreeTableSpike',
	#superclass : 'SpPresenter',
	#instVars : [
		'tree',
		'log'
	],
	#category : 'Calypso-Spec-Spike-Tests',
	#package : 'Calypso-Spec-Spike-Tests'
}

{ #category : 'examples' }
ClySpTreeTableSpike class >> example [
	<example>

	^ self new
		  rows: ClySpRowSpike sampleRows;
		  open
]

{ #category : 'private' }
ClySpTreeTableSpike >> checkBoxColumn [
	"It draws a checkbox in every row"

	^ (SpCheckBoxTableColumn evaluated: [ :row | (row extras , row icons) includes: true ])
		  onActivation: [ :row | log add: row name ];
		  beNotExpandable;
		  yourself
]

{ #category : 'initialization' }
ClySpTreeTableSpike >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: tree;
		  yourself
]

{ #category : 'private' }
ClySpTreeTableSpike >> extraColumn [

	^ (SpImageTableColumn evaluated: [ :row |
			   self imageNamed: (row extras detect: [ :each | (each isKindOf: Boolean) not ] ifNone: [ nil ]) ])
		  beNotExpandable;
		  yourself
]

{ #category : 'private' }
ClySpTreeTableSpike >> iconColumn [
	"A column gives one icon per row: no button, no checkbox, no second icon"

	^ (SpImageTableColumn evaluated: [ :row |
			   self imageNamed: (row icons detect: [ :each | (each isKindOf: Boolean) not ] ifNone: [ nil ]) ])
		  beNotExpandable;
		  yourself
]

{ #category : 'private' }
ClySpTreeTableSpike >> imageNamed: anIconSpec [

	anIconSpec ifNil: [ ^ nil ].
	^ self iconNamed: (anIconSpec isSymbol
			   ifTrue: [ anIconSpec ]
			   ifFalse: [ anIconSpec first ])
]

{ #category : 'initialization' }
ClySpTreeTableSpike >> initializePresenters [

	log := OrderedCollection new.
	tree := self newTreeTable
		        beResizable;
		        hideColumnHeaders;
		        children: [ :row | row children ];
		        addColumn: (SpCompositeTableColumn new
			         addColumn: self iconColumn;
			         addColumn: self nameColumn;
			         addColumn: self extraColumn;
			         addColumn: self checkBoxColumn;
			         yourself);
		        yourself
]

{ #category : 'initialization' }
ClySpTreeTableSpike >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Spike: SpTreeTablePresenter';
		initialExtent: 420 @ 420
]

{ #category : 'accessing' }
ClySpTreeTableSpike >> log [

	^ log
]

{ #category : 'private' }
ClySpTreeTableSpike >> nameColumn [

	^ (SpStringTableColumn evaluated: [ :row | row name ])
		  displayColor: [ :row | row color ];
		  displayBold: [ :row | row isStyled: #bold ];
		  displayItalic: [ :row | row isStyled: #italic ];
		  displayStrikethrough: [ :row | row isStyled: #struckOut ];
		  displayBackgroundColor: [ :row |
			  row isHighlighted ifTrue: [ Smalltalk ui theme lightBackgroundColor ] ];
		  yourself
]

{ #category : 'accessing' }
ClySpTreeTableSpike >> rows: rows [

	tree roots: rows
]

{ #category : 'accessing' }
ClySpTreeTableSpike >> tree [

	^ tree
]
