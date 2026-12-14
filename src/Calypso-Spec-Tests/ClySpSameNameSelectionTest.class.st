"
I check what the method pane selects when its list shows methods of the same name side by side: the user shows the inherited methods, or selects several classes.
"
Class {
	#name : 'ClySpSameNameSelectionTest',
	#superclass : 'ClySpBrowserTest',
	#category : 'Calypso-Spec-Tests-Acceptance',
	#package : 'Calypso-Spec-Tests',
	#tag : 'Acceptance'
}

{ #category : 'testing' }
ClySpSameNameSelectionTest class >> isAbstract [

	^ self == ClySpSameNameSelectionTest
]

{ #category : 'tests' }
ClySpSameNameSelectionTest >> testMethodAddedElsewhereKeepsTheInheritedMethodSelected [
	"The user selects x and the inherited y in one subclass, and then clicks the other subclass"

	| superclass class otherClass |
	superclass := self newClassWithMethods: #( #y ).
	class := self newSubclassOf: superclass withMethods: #( #x ).
	otherClass := self newSubclassOf: superclass withMethods: #( #x ).
	browser openOnClass: class.
	browser showInheritedMethods.
	browser selectMethods: { (class >> #x). (superclass >> #y) }.
	browser selectClass: otherClass.
	browser showInheritedMethods.
	self assert: browser selectedMethods asSet equals: { (otherClass >> #x). (superclass >> #y) } asSet.

	browser changeSystemBy: [ otherClass compile: 'y ^ nil' ].

	self assert: (browser shownMethods includes: otherClass >> #y).
	self assert: browser selectedMethods asSet equals: { (otherClass >> #x). (superclass >> #y) } asSet
]

{ #category : 'tests' }
ClySpSameNameSelectionTest >> testMethodSelectedByItsNameStaysSelectedWhenTheUsersMethodComesBack [
	"The user may be reading the method of the other class, so the browser keeps it until the user clicks another class"

	| class otherClass |
	class := self newClassWithMethods: #( #x ).
	otherClass := self newClassWithMethods: #( #x ).
	browser openOnClass: class.
	browser selectMethod: class >> #x.
	browser changeSystemBy: [ class removeSelector: #x ].
	browser selectClasses: { class. otherClass }.
	self assert: browser selectedMethods equals: { (otherClass >> #x) }.

	browser changeSystemBy: [ class compile: 'x ^ nil' ].
	self assert: (browser shownMethods includes: class >> #x).
	self assert: browser selectedMethods equals: { (otherClass >> #x) }.

	browser selectClass: class.
	self assert: browser selectedMethods equals: { (class >> #x) }
]

{ #category : 'tests' }
ClySpSameNameSelectionTest >> testMethodThatReplacesTwoOfTheSameNameStaysTheOnlyOneSelected [

	| class otherClass |
	class := self newClassWithMethods: #( #x ).
	otherClass := self newClassWithMethods: #( #x ).
	browser openOnClass: class.
	browser selectClasses: { class. otherClass }.
	browser selectMethods: { (class >> #x). (otherClass >> #x) }.

	"x is removed from the first class while the user looks at the other one"
	browser selectClass: otherClass.
	browser changeSystemBy: [ class removeSelector: #x ].
	browser selectClasses: { class. otherClass }.
	self assert: browser selectedMethods equals: { (otherClass >> #x) }.

	browser changeSystemBy: [ class compile: 'x ^ nil' ].

	self assert: (browser shownMethods includes: class >> #x).
	self assert: browser selectedMethods equals: { (otherClass >> #x) }
]

{ #category : 'tests' }
ClySpSameNameSelectionTest >> testMethodsOfTheSameNameStaySelectedWhenReturningToTheirClasses [

	| class otherClass |
	class := self newClassWithMethods: #( #x ).
	otherClass := self newClassWithMethods: #( #x ).
	browser openOnClass: class.
	browser selectClasses: { class. otherClass }.
	browser selectMethods: { (class >> #x). (otherClass >> #x) }.

	browser selectClass: otherClass.
	self assert: browser selectedMethods equals: { (otherClass >> #x) }.

	browser selectClasses: { class. otherClass }.
	self assert: browser selectedMethods asSet equals: { (class >> #x). (otherClass >> #x) } asSet
]

{ #category : 'tests' }
ClySpSameNameSelectionTest >> testOverrideStaysSelectedWhenTheInheritedMethodsAreShown [

	| superclass subclass |
	superclass := self newClassWithMethods: #( #x ).
	subclass := self newSubclassOf: superclass withMethods: #( #x ).
	browser openOnClass: subclass.
	browser selectMethod: subclass >> #x.

	browser showInheritedMethods.
	self assert: (browser shownMethods includes: superclass >> #x).
	self assert: browser selectedMethods equals: { (subclass >> #x) }.

	browser hideInheritedMethods.
	self assert: browser selectedMethods equals: { (subclass >> #x) }
]

{ #category : 'tests' }
ClySpSameNameSelectionTest >> testUsersMethodIsSelectedWhenTheInheritedMethodsAreShown [
	"The user selects the x of the superclass. In the subclass, it is selected only when the inherited methods are shown"

	| superclass subclass |
	superclass := self newClassWithMethods: #( #x ).
	subclass := self newSubclassOf: superclass withMethods: #( #x ).
	browser openOnClass: superclass.
	browser selectMethod: superclass >> #x.
	browser selectClass: subclass.
	self assert: browser selectedMethods equals: { (subclass >> #x) }.

	browser showInheritedMethods.
	self assert: browser selectedMethods equals: { (superclass >> #x) }.

	browser hideInheritedMethods.
	self assert: browser selectedMethods equals: { (subclass >> #x) }
]
