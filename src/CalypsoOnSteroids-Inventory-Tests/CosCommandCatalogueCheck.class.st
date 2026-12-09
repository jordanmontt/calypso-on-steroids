"
I fail when the commands of Calypso no longer match the committed catalogue, and list the lines that changed. The build runs me, so a command added or changed in Calypso fails it until the catalogue is regenerated; CI also runs me every week, for the weeks without a push.
"
Class {
	#name : 'CosCommandCatalogueCheck',
	#superclass : 'TestCase',
	#category : 'CalypsoOnSteroids-Inventory-Tests',
	#package : 'CalypsoOnSteroids-Inventory-Tests'
}

{ #category : 'private' }
CosCommandCatalogueCheck >> changesFrom: committedLines to: currentLines [

	^ String streamContents: [ :stream |
		  stream
			  nextPutAll:
				  'The commands of Calypso changed since the committed catalogue. Regenerate docs/features/command-catalogue.md as its last section says.';
			  lf.
		  (currentLines copyWithoutAll: committedLines) do: [ :each |
			  stream
				  nextPutAll: '+ ' , each;
				  lf ].
		  (committedLines copyWithoutAll: currentLines) do: [ :each |
			  stream
				  nextPutAll: '- ' , each;
				  lf ] ]
]

{ #category : 'tests' }
CosCommandCatalogueCheck >> testCommittedCatalogueMatchesTheImage [

	| committed current |
	committed := CosCommandCatalogue committedFile contents.
	current := CosCommandCatalogue ofImage markdown.
	self assert: committed = current description: [ self changesFrom: committed lines to: current lines ]
]
