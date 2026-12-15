"
I open the two trees of the experiment on Spec in `docs/spikes/S-2.md`, save their pictures, click in them and measure them. Only the speed of Calypso's Morphic method pane is measured too, to compare. I am not run in the CI.
"
Class {
	#name : 'ClySpRowsSpikeTest',
	#superclass : 'ClySpTestCase',
	#instVars : [
		'presenter'
	],
	#category : 'Calypso-Spec-Spike-Tests',
	#package : 'Calypso-Spec-Spike-Tests'
}

{ #category : 'private' }
ClySpRowsSpikeTest >> applicationWithStyles [

	^ SpApplication new
		  addStyleSheetFromString: '.application [
	.smaller [ Font { #size: 8 } ],
	.iconSize [ Geometry { #width: 16, #height: 16 } ],
	.highlighted [ Draw { #backgroundColor: EnvironmentColor(#lightBackground) } ] ]';
		  yourself
]

{ #category : 'private' }
ClySpRowsSpikeTest >> directory [

	^ (FileLocator temp / 'spike-s2') ensureCreateDirectory
]

{ #category : 'private' }
ClySpRowsSpikeTest >> inTheUIProcess: aBlock [
	"Run from the browser's button, the test is already in the UI process: deferring aBlock would wait forever"

	| done result |
	self isInTheUIProcess ifTrue: [ ^ aBlock value ].
	done := Semaphore new.
	self currentWorld defer: [
		result := aBlock value.
		done signal ].
	done wait.
	^ result
]

{ #category : 'private' }
ClySpRowsSpikeTest >> isInTheUIProcess [

	^ Processor activeProcess == MorphicUIManager uiProcess
]

{ #category : 'private' }
ClySpRowsSpikeTest >> letTheWindowDraw [
	"In the UI process, nothing is drawn while the test waits: one cycle of the world draws it"

	self isInTheUIProcess ifTrue: [ ^ self currentWorld doOneCycle ].
	(Delay forMilliseconds: 200) wait
]

{ #category : 'private' }
ClySpRowsSpikeTest >> log: aString [

	(self directory / 'results.txt') asFileReference writeStreamDo: [ :stream |
		stream
			setToEnd;
			nextPutAll: aString;
			lf ]
]

{ #category : 'private' }
ClySpRowsSpikeTest >> measure: aPresenterClass as: aName [

	| opening expanding table refreshing |
	presenter := aPresenterClass new.
	presenter rows: ClySpRowSpike longRows.
	opening := [
	           presenter open.
	           self currentWorld doOneCycle ] timeToRun asMilliSeconds.
	expanding := [
	             presenter tree expandAll.
	             self currentWorld doOneCycle ] timeToRun asMilliSeconds.
	table := presenter tree adapter widget.
	self timeToScroll: table rows: table numberOfRows.
	self log: aName , ', ' , table numberOfRows printString , ' rows: open ' , opening printString , ' ms, expand all ' , expanding printString , ' ms, '
		, (self timeToScroll: table rows: table numberOfRows)
]

{ #category : 'private' }
ClySpRowsSpikeTest >> partsOfRowNamed: aName [
	"The widgets of the row, from left to right"

	| container row |
	container := presenter tree adapter widget container.
	row := container submorphs detect: [ :each |
		       (each isKindOf: FTTableRowMorph) and: [ each allMorphs anySatisfy: [ :morph | (morph respondsTo: #contents) and: [ morph contents asString = aName ] ] ] ].
	^ row allMorphs
]

{ #category : 'private' }
ClySpRowsSpikeTest >> pictureOfTheRowsAbove: aHeight [

	^ (presenter window adapter widget imageForm copy: (0 @ 30 corner: 420 @ aHeight)) bits copy
]

{ #category : 'private' }
ClySpRowsSpikeTest >> rowMorphNamed: aName [

	| index |
	index := presenter tree adapter widget dataSource allShownItems findFirst: [ :each | each data name = aName ].
	^ presenter tree adapter widget container rowMorphAt: index
]

{ #category : 'private' }
ClySpRowsSpikeTest >> savePictureAs: aName [
	"Let the window draw first, then take its picture in the UI process: from the process of the test, the two would clash"

	self letTheWindowDraw.
	self inTheUIProcess: [
		PNGReadWriter
			putForm: presenter window adapter widget imageForm
			onFileNamed: (self directory / aName) fullName ].
	self log: aName , ' rows above y 280: ' , (self inTheUIProcess: [ self pictureOfTheRowsAbove: 280 ]) hash printString
]

{ #category : 'running' }
ClySpRowsSpikeTest >> tearDown [

	presenter ifNotNil: [ presenter withWindowDo: [ :window | window close ] ].
	super tearDown
]

{ #category : 'tests' }
ClySpRowsSpikeTest >> testClickInTheTreeList [

	self inTheUIProcess: [
		presenter := ClySpTreeListSpike new rows: ClySpRowSpike sampleRows; yourself.
		presenter open.
		presenter tree expandPath: #( 1 ) ].
	self letTheWindowDraw.
	{
		('testFoo (circle)' -> #AlphaImageMorph).
		('printOn: (both arrows)' -> #AlphaImageMorph).
		('Point' -> #CheckboxButtonMorph).
		('testFoo (circle)' -> #LabelMorph) } do: [ :each |
		self inTheUIProcess: [
			presenter log removeAll.
			((self partsOfRowNamed: each key) detect: [ :part | part class name = each value ]) simulateClick ].
		self letTheWindowDraw.
		self log: 'click ' , each printString , ' -> log ' , presenter log asArray printString , ' selected '
			, (presenter tree selectedItems collect: [ :row | row name ] as: Array) printString ]
]

{ #category : 'tests' }
ClySpRowsSpikeTest >> testDrawASpinner [
	"The spinner in the last row, then in the first one, and the same rows without a spinner"

	#( last first none ) do: [ :place |
		| rows spinning |
		rows := ClySpRowSpike sampleRows.
		spinning := (ClySpRowSpike named: 'running tests') icons: #( spinner ); yourself.
		place = #last ifTrue: [ rows := rows copyWith: spinning ].
		place = #first ifTrue: [ rows := { spinning } , rows ].
		presenter := ClySpTreeListSpike new.
		presenter application: self applicationWithStyles.
		presenter rows: rows.
		presenter open.
		1 to: 3 do: [ :cycle |
			self savePictureAs: 'spinner-' , place , cycle printString , '.png'.
			self log: place , ' cycle ' , cycle printString , ': first row shown ' , presenter tree adapter widget showIndex printString , ', heights '
				, ((1 to: presenter tree adapter widget numberOfRows) collect: [ :index | presenter tree adapter widget dataSource rowHeight: index ]) asArray printString ].
		presenter withWindowDo: [ :window | window close ] ]
]

{ #category : 'tests' }
ClySpRowsSpikeTest >> testDrawTheOtherStyles [

	| rows |
	rows := ClySpRowSpike sampleRows , {
			        ((ClySpRowSpike named: 'smaller text') styles: #( smaller ); yourself).
			        ((ClySpRowSpike named: 'running tests') icons: #( spinner ); yourself) }.
	self inTheUIProcess: [
		presenter := ClySpTreeListSpike new.
		presenter application: self applicationWithStyles.
		presenter rows: rows.
		presenter open.
		presenter tree expandPath: #( 1 ) ].
	self savePictureAs: 'treeList3.png'
]

{ #category : 'tests' }
ClySpRowsSpikeTest >> testDrawTheTreeList [

	presenter := ClySpTreeListSpike new rows: ClySpRowSpike sampleRows; yourself.
	presenter open.
	presenter tree expandPath: #( 1 ).
	self savePictureAs: 'treeList.png'
]

{ #category : 'tests' }
ClySpRowsSpikeTest >> testDrawTheTreeTable [

	presenter := ClySpTreeTableSpike new rows: ClySpRowSpike sampleRows; yourself.
	presenter open.
	presenter tree expandPath: #( 1 ).
	self savePictureAs: 'treeTable.png'
]

{ #category : 'tests' }
ClySpRowsSpikeTest >> testMissingRowsWithASpinner [
	"The rows above the spinner never change, so all their pictures must be the same"

	self timeLimit: 1 minute.
	#( true false ) do: [ :isSpinning |
		| rows pictures |
		rows := ClySpRowSpike sampleRows.
		isSpinning ifTrue: [
			rows := rows copyWith: ((ClySpRowSpike named: 'running tests') icons: #( spinner ); yourself) ].
		presenter := ClySpTreeListSpike new.
		presenter application: self applicationWithStyles.
		presenter rows: rows.
		presenter open.
		self letTheWindowDraw.
		pictures := (1 to: 20) collect: [ :each |
			            self letTheWindowDraw.
			            self pictureOfTheRowsAbove: 225 ].
		self log: 'spinner ' , isSpinning printString , ', in the test process: different pictures ' , pictures asSet size printString.
		pictures := (1 to: 20) collect: [ :each |
			            self letTheWindowDraw.
			            self inTheUIProcess: [ self pictureOfTheRowsAbove: 225 ] ].
		self log: 'spinner ' , isSpinning printString , ', in the UI process: different pictures ' , pictures asSet size printString.
		presenter withWindowDo: [ :window | window close ] ]
]

{ #category : 'tests' }
ClySpRowsSpikeTest >> testRefreshOfTheTreeList [

	| rows table |
	rows := ClySpRowSpike sampleRows.
	presenter := ClySpTreeListSpike new rows: rows; yourself.
	presenter open.
	presenter tree expandPath: #( 1 ).
	presenter tree selectItem: rows fourth.
	self currentWorld doOneCycle.
	table := presenter tree adapter widget.
	rows fourth name: 'renamed'.
	presenter tree refresh.
	self currentWorld doOneCycle.
	self log: 'refresh: rows ' , table numberOfRows printString , ', selected ' , (presenter tree selectedItems collect: [ :each | each name ] as: Array) printString , ', drawn '
		, (table container allMorphs anySatisfy: [ :each | (each respondsTo: #contents) and: [ each contents asString = 'renamed' ] ]) printString.
	presenter tree updateRootsKeepingSelection: rows copy.
	self currentWorld doOneCycle.
	self log: 'new roots: rows ' , presenter tree adapter widget numberOfRows printString , ', selected ' , (presenter tree selectedItems collect: [ :each | each name ] as: Array) printString
]

{ #category : 'tests' }
ClySpRowsSpikeTest >> testRunsFromTheUIProcess [
	"As when the tests are run from the browser's button"

	| result |
	self timeLimit: 2 minutes.
	result := self inTheUIProcess: [
		          (TestSuite named: 'spike S-2')
			          addTests: ((self class allTestSelectors copyWithout: testSelector) collect: [ :each | self class selector: each ]);
			          run ].
	self assert: result hasPassed description: [ result printString ]
]

{ #category : 'tests' }
ClySpRowsSpikeTest >> testSpeedOfTheMorphicMethodPane [
	"The method pane of a class with many methods, as the reference"

	| browser table |
	browser := ClyFullBrowserMorph openOnClass: Morph.
	browser window extent: 1000 @ 820.
	self currentWorld doOneCycle.
	table := browser methodView table.
	self timeToScroll: table rows: table numberOfRows.
	self log: 'morphic, ' , table numberOfRows printString , ' rows: ' , (self timeToScroll: table rows: table numberOfRows).
	browser window close
]

{ #category : 'tests' }
ClySpRowsSpikeTest >> testSpeedOfTheTreeList [

	self measure: ClySpTreeListSpike as: 'tree list'
]

{ #category : 'tests' }
ClySpRowsSpikeTest >> testSpeedOfTheTreeTable [

	self measure: ClySpTreeTableSpike as: 'tree table'
]

{ #category : 'private' }
ClySpRowsSpikeTest >> timeToScroll: aTable rows: rowCount [
	"Milliseconds to build and draw one page of rows, on average over the pages of the whole list"

	| pages pageSize milliseconds |
	pageSize := aTable container calculateExactVisibleRows floor max: 1.
	pages := (1 to: rowCount by: pageSize) asArray.
	milliseconds := self inTheUIProcess: [
		                [
		                pages do: [ :each |
			                aTable moveShowIndexTo: each.
			                aTable imageForm ] ] timeToRun asMilliSeconds ].
	^ pages size printString , ' pages of ' , pageSize printString , ' rows, ' , (milliseconds / pages size) asFloat rounded printString , ' ms a page'
]
