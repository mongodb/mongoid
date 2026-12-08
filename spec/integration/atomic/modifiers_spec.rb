# frozen_string_literal: true

require 'spec_helper'

describe Mongoid::Atomic::Modifiers do
  let(:modifiers) do
    described_class.new
  end

  context 'when performing multiple operations with similar keys' do
    let(:pushes) do
      { 'addresses.0.locations' => { 'street' => 'Bond St' } }
    end

    let(:similar1) do
      { 'dresses' => { 'color' => 'red' } }
    end

    let(:similar2) do
      { 'ses.0.foo' => { 'baz' => 'qux' } }
    end

    before do
      modifiers.send(operation, pushes)
      modifiers.send(operation, similar1)
      modifiers.send(operation, similar2)
    end

    context 'push' do
      let(:operation) { :push }

      it 'adds all modifiers to top level' do
        expect(modifiers).to eq({ '$push' => {
                                  'addresses.0.locations' => { '$each' => [ { 'street' => 'Bond St' } ] },
                                  'dresses' => { '$each' => [ { 'color' => 'red' } ] },
                                  'ses.0.foo' => { '$each' => [ { 'baz' => 'qux' } ] }
                                } })
      end
    end

    context 'pull' do
      let(:operation) { :pull }

      it 'adds all modifiers to top level' do
        expect(modifiers).to eq({ '$pull' => {
                                  'addresses.0.locations' => { 'street' => 'Bond St' },
                                  'dresses' => { 'color' => 'red' },
                                  'ses.0.foo' => { 'baz' => 'qux' }
                                } })
      end
    end

    context 'pull_all' do
      let(:operation) { :pull_all }

      it 'adds all modifiers to top level' do
        expect(modifiers).to eq({ '$pullAll' => {
                                  'addresses.0.locations' => { 'street' => 'Bond St' },
                                  'dresses' => { 'color' => 'red' },
                                  'ses.0.foo' => { 'baz' => 'qux' }
                                } })
      end
    end

    context 'add_to_set' do
      let(:operation) { :add_to_set }

      it 'adds all modifiers to top level' do
        expect(modifiers).to eq({ '$addToSet' => {
                                  'addresses.0.locations' => { '$each' => { 'street' => 'Bond St' } },
                                  'dresses' => { '$each' => { 'color' => 'red' } },
                                  'ses.0.foo' => { '$each' => { 'baz' => 'qux' } }
                                } })
      end
    end

    context 'set' do
      let(:operation) { :set }

      it 'adds all modifiers to top level' do
        expect(modifiers).to eq({ '$set' => {
                                  'addresses.0.locations' => { 'street' => 'Bond St' },
                                  'dresses' => { 'color' => 'red' },
                                  'ses.0.foo' => { 'baz' => 'qux' }
                                } })
      end
    end

    context 'unset' do
      let(:operation) { :unset }

      let(:pushes) do
        [ :foobar ]
      end

      let(:similar1) do
        [ :foo ]
      end

      let(:similar2) do
        [ :bar ]
      end

      it 'adds all modifiers to top level' do
        expect(modifiers).to eq('$unset' => {
                                  'foobar' => true,
                                  'foo' => true,
                                  'bar' => true
                                })
      end
    end
  end

  context 'when setting and then unsetting an embedded field' do
    let(:book1) { ModifierModels::Book.new(title: 'Slaughterhouse-Five', foreword: ModifierModels::Foreword.new(text: 'Introduction')) }
    let(:book2) { ModifierModels::Book.new(title: "Cat's Cradle") }
    let(:books) { [ book1, book2 ] }
    let(:library) { ModifierModels::Library.create!(name: 'City Library', books: books) }

    let(:new_book) { ModifierModels::Book.new(title: 'Breakfast of Champions', foreword: ModifierModels::Foreword.new(text: 'Foreword')) }

    before do
      # prepare the '$set' operation
      library.assign_attributes(books: [ book1, book2, new_book ])
      # prepare the '$unset' operation
      library.books[0].assign_attributes(foreword: nil)
    end

    it 'does not fail because of the conflict' do
      expect { library.save! }.not_to raise_error

      library.reload
      expect(library.books[0].foreword).to be_nil
      expect(library.books[2].foreword).not_to be_nil
    end
  end

  context 'when adding to a set on an existing embedded document and pushing a new one' do
    let(:badges) { Array.new(2) { ModifierModels::Badge.create! } }
    let(:roster) do
      ModifierModels::Roster.create!(players: [
                                       ModifierModels::Player.new(badges: [ badges[0] ]),
                                       ModifierModels::Player.new(badges: [ badges[0] ])
                                     ])
    end

    before do
      roster.reload
      roster.players.build
      player = roster.players[0]
      player.badge_ids = player.badge_ids + [ badges[1].id ]
      roster.save!
      roster.reload
    end

    it 'applies both operations' do
      expect(roster.players.size).to eq(3)
      expect(roster.players[0].badge_ids).to eq([ badges[0].id, badges[1].id ])
      expect(roster.players[1].badge_ids).to eq([ badges[0].id ])
    end
  end

  context 'when pulling all from an existing embedded document and pushing a new one' do
    let(:badges) { Array.new(2) { ModifierModels::Badge.create! } }
    let(:roster) do
      ModifierModels::Roster.create!(players: [
                                       ModifierModels::Player.new(badges: badges),
                                       ModifierModels::Player.new
                                     ])
    end

    before do
      roster.reload
      roster.players.build
      player = roster.players[0]
      player.badge_ids = player.badge_ids.drop(1)
      roster.save!
      roster.reload
    end

    it 'applies both operations' do
      expect(roster.players.size).to eq(3)
      expect(roster.players[0].badge_ids).to eq([ badges[1].id ])
    end
  end

  context 'when unsetting a field on an existing embedded document and pushing a new one' do
    let(:roster) do
      ModifierModels::Roster.create!(players: [
                                       ModifierModels::Player.new(medal: ModifierModels::Medal.new),
                                       ModifierModels::Player.new
                                     ])
    end

    before do
      roster.reload
      roster.players.build
      roster.players[0].assign_attributes(medal: nil)
      roster.save!
      roster.reload
    end

    it 'applies both operations' do
      expect(roster.players.size).to eq(3)
      expect(roster.players[0].medal).to be_nil
    end
  end

  context 'when unsetting an embedded field and pulling a sibling' do
    let(:roster) do
      ModifierModels::Roster.create!(players: [
                                       ModifierModels::Player.new(medal: ModifierModels::Medal.new),
                                       ModifierModels::Player.new(medal: ModifierModels::Medal.new)
                                     ])
    end

    before do
      roster.reload
      roster.add_atomic_pull(roster.players[0])
      roster.players[1].assign_attributes(medal: nil)
    end

    it 'fails without changing stored data' do
      # $pull shifts array elements, so these operations cannot be safely
      # applied in separate writes; MongoDB rejects them in a single write.
      expect { roster.save! }.to raise_error(Mongo::Error::OperationFailure)

      roster.reload
      expect(roster.players.size).to eq(2)
      expect(roster.players[0].medal).not_to be_nil
      expect(roster.players[1].medal).not_to be_nil
    end
  end

  context 'when removing a preceding sibling after the atomic updates were built without being saved' do
    let(:badges) { Array.new(2) { ModifierModels::Badge.create! } }
    let(:roster) do
      ModifierModels::Roster.create!(players: %w[a b c].map do |nickname|
        ModifierModels::Player.new(nickname: nickname, badges: [ badges[0] ])
      end)
    end

    let(:delete_sibling) do
      ->(parent, player) { parent.players.delete(player) }
    end

    let(:destroy_sibling_through_nested_attributes) do
      ->(parent, player) { parent.players_attributes = [ { id: player.id, _destroy: true } ] }
    end

    before do
      roster.reload
      first_player, second_player, = roster.players.to_a
      change.call(second_player)
      # Builds the atomic updates while the second player is still at
      # index 1.
      roster.touch
      remove.call(roster, first_player)
    end

    shared_examples 'changes only the moved sibling' do
      it 'changes only the moved sibling' do
        roster.save!
        roster.reload
        expect(roster.players.map(&:nickname)).to eq(%w[b c])
        expect(roster.players[0].badge_ids).to eq(expected_badge_ids)
        expect(roster.players[1].badge_ids).to eq([ badges[0].id ])
      end
    end

    context 'when removing from the foreign keys' do
      let(:change) { ->(player) { player.badge_ids = [] } }
      let(:expected_badge_ids) { [] }

      context 'when the sibling is deleted immediately' do
        let(:remove) { delete_sibling }

        it_behaves_like 'changes only the moved sibling'
      end

      context 'when the sibling is destroyed through nested attributes' do
        let(:remove) { destroy_sibling_through_nested_attributes }

        it_behaves_like 'changes only the moved sibling'
      end
    end

    context 'when adding to the foreign keys' do
      let(:change) { ->(player) { player.badge_ids = player.badge_ids + [ badges[1].id ] } }
      let(:expected_badge_ids) { [ badges[0].id, badges[1].id ] }

      context 'when the sibling is deleted immediately' do
        let(:remove) { delete_sibling }

        it_behaves_like 'changes only the moved sibling'
      end

      context 'when the sibling is destroyed through nested attributes' do
        let(:remove) { destroy_sibling_through_nested_attributes }

        it 'targets the moved sibling at its current index' do
          updates = roster.atomic_updates
          add_to_sets = updates.fetch('$addToSet', {}).merge(updates.fetch(:conflicts, {}).fetch('$addToSet', {}))
          expect(add_to_sets.keys).to eq([ 'players.0.badge_ids' ])
        end
      end
    end
  end

  context 'when reverting a foreign key change after the atomic updates were built without being saved' do
    let(:badges) { Array.new(2) { ModifierModels::Badge.create! } }
    let(:roster) do
      ModifierModels::Roster.create!(players: [ ModifierModels::Player.new(badges: [ badges[0] ]) ])
    end

    before do
      roster.reload
      player = roster.players.first
      player.badge_ids = player.badge_ids + [ badges[1].id ]
      roster.touch
      player.badge_ids = [ badges[0].id ]
      roster.save!
      roster.reload
    end

    it 'does not write the reverted change' do
      expect(roster.players[0].badge_ids).to eq([ badges[0].id ])
    end
  end

  context 'when changing foreign keys of a remaining nested document after pulling its sibling' do
    let(:badges) { Array.new(2) { ModifierModels::Badge.create! } }
    let(:roster) do
      ModifierModels::Roster.create!(players: [
                                       ModifierModels::Player.new(badges: [ badges[0] ]),
                                       ModifierModels::Player.new(
                                         badges: [ badges[0] ],
                                         awards: [
                                           ModifierModels::Award.new(name: 'first', badges: [ badges[0] ]),
                                           ModifierModels::Award.new(name: 'second', badges: [ badges[0] ])
                                         ]
                                       )
                                     ])
    end

    before do
      roster.reload
      first_player, second_player = roster.players.to_a
      first_award, second_award = second_player.awards.to_a
      # The change on the first player comes before the nested $pull on the
      # same root. The change on the second award uses its position after
      # the $pull.
      change.call(first_player)
      roster.players_attributes = [
        { id: second_player.id, awards_attributes: [ { id: first_award.id, _destroy: true } ] }
      ]
      change.call(second_award)
    end

    context 'when adding to the foreign keys' do
      let(:change) do
        ->(doc) { doc.badge_ids = doc.badge_ids + [ badges[1].id ] }
      end

      it 'fails without changing stored data' do
        # The $addToSet for the second award would hit the first award if it
        # were applied before the $pull, so it stays in the same update.
        expect { roster.save! }.to raise_error(Mongo::Error::OperationFailure)

        roster.reload
        expect(roster.players[0].badge_ids).to eq([ badges[0].id ])
        expect(roster.players[1].awards.map(&:name)).to eq(%w[first second])
        expect(roster.players[1].awards.map(&:badge_ids)).to eq([ [ badges[0].id ], [ badges[0].id ] ])
      end
    end

    context 'when removing from the foreign keys' do
      let(:change) do
        ->(doc) { doc.badge_ids = [] }
      end

      it 'applies the change to the remaining nested document' do
        roster.save!

        roster.reload
        expect(roster.players[0].badge_ids).to eq([])
        expect(roster.players[1].awards.map(&:name)).to eq([ 'second' ])
        expect(roster.players[1].awards[0].badge_ids).to eq([])
      end
    end
  end

  context 'when renaming a remaining nested document after pulling a preceding sibling and its sibling' do
    let(:roster) do
      ModifierModels::Roster.create!(players: [
                                       ModifierModels::Player.new(nickname: 'a'),
                                       ModifierModels::Player.new(nickname: 'b'),
                                       ModifierModels::Player.new(
                                         nickname: 'c',
                                         awards: [
                                           ModifierModels::Award.new(name: 'first'),
                                           ModifierModels::Award.new(name: 'second')
                                         ]
                                       )
                                     ])
    end

    before do
      roster.reload
      first_player, second_player, third_player = roster.players.to_a
      first_award, second_award = third_player.awards.to_a
      roster.players_attributes = [
        { id: first_player.id, _destroy: true },
        { id: second_player.id, nickname: 'B' },
        { id: third_player.id, awards_attributes: [
          { id: first_award.id, _destroy: true },
          { id: second_award.id, name: 'SECOND' }
        ] }
      ]
    end

    it 'fails without changing stored data' do
      # Both $pulls stay in the main update. The rename of the second award
      # would hit the first award if it were applied before the nested $pull.
      expect { roster.save! }.to raise_error(Mongo::Error::OperationFailure)

      roster.reload
      expect(roster.players.map(&:nickname)).to eq(%w[a b c])
      expect(roster.players[2].awards.map(&:name)).to eq(%w[first second])
    end
  end

  context 'when adding a nested document and pulling a sibling' do
    let(:roster) do
      ModifierModels::Roster.create!(players: [
                                       ModifierModels::Player.new(nickname: 'a'),
                                       ModifierModels::Player.new(
                                         nickname: 'b',
                                         awards: [ ModifierModels::Award.new(name: 'first') ]
                                       )
                                     ])
    end

    before do
      roster.reload
      first_player, second_player = roster.players.to_a
      second_player.awards.build(name: 'second')
      roster.players_attributes = [ { id: first_player.id, _destroy: true } ]
    end

    it 'applies both operations' do
      roster.save!

      roster.reload
      expect(roster.players.map(&:nickname)).to eq([ 'b' ])
      expect(roster.players[0].awards.map(&:name)).to eq(%w[first second])
    end
  end

  context 'when assigning embeds_many attributes on a new embedded document' do
    let(:cabinet) do
      ModifierModels::Cabinet.create!
    end

    before do
      cabinet.reload
    end

    context 'when the nested documents are assigned on the built document' do
      before do
        cabinet.build_drawer(matcher: 'all')
        cabinet.drawer.assign_attributes(items: [ { name: 'a' } ])
      end

      it 'saves without conflicting $set paths' do
        expect { cabinet.save! }.not_to raise_error

        cabinet.reload
        expect(cabinet.drawer.matcher).to eq('all')
        expect(cabinet.drawer.items.map(&:name)).to eq([ 'a' ])
      end
    end

    context 'when the nested documents are assigned via the parent' do
      before do
        cabinet.assign_attributes(drawer: { matcher: 'all', items: [ { name: 'a' } ] })
      end

      it 'saves without conflicting $set paths' do
        expect { cabinet.save! }.not_to raise_error

        cabinet.reload
        expect(cabinet.drawer.matcher).to eq('all')
        expect(cabinet.drawer.items.map(&:name)).to eq([ 'a' ])
      end
    end

    context 'when an assigned child has its own embedded collection' do
      let(:item) { ModifierModels::Item.new(name: 'a') }

      before do
        item.assign_attributes(widgets: [ { label: 'w' } ])
        cabinet.build_drawer(matcher: 'all')
        cabinet.drawer.assign_attributes(items: [ item ])
      end

      it 'does not write the child collection to the root document' do
        expect { cabinet.save! }.not_to raise_error

        stored = ModifierModels::Cabinet.collection.find(_id: cabinet.id).first
        expect(stored.keys).to contain_exactly('_id', 'drawer')
        expect(stored['drawer']['items'].first['widgets'].first['label']).to eq('w')
      end
    end
  end

  context 'when moving an existing embedded document with pending nested changes' do
    let(:cabinet) do
      cabinet = ModifierModels::Cabinet.find(ModifierModels::Cabinet.create!.id)
      cabinet.build_source(items: [ { name: 'old' } ])
      cabinet.save!
      ModifierModels::Cabinet.find(cabinet.id)
    end

    let(:item) { cabinet.source.items.first }

    before do
      item.assign_attributes(widgets: [ { label: 'w' } ])
      cabinet.drawer.assign_attributes(items: [ item ])
    end

    it 'does not retain an atomic set at the old path' do
      expect(cabinet.atomic_updates.fetch('$set', {}).keys).to contain_exactly('drawer')
    end

    it 'saves the moved document and replaces the source without duplicates' do
      item_id = item.id
      cabinet.source.assign_attributes(items: [ { name: 'new' } ])
      cabinet.save!

      stored = ModifierModels::Cabinet.collection.find(_id: cabinet.id).first
      expect(stored['source']['items'].map { |doc| doc['name'] }).to eq([ 'new' ])
      expect(stored['drawer']['items'].map { |doc| doc['_id'] }).to eq([ item_id ])
      expect(stored['drawer']['items'].first['name']).to eq('old')
      expect(stored['drawer']['items'].first['widgets'].map { |doc| doc['label'] }).to eq([ 'w' ])
    end

    it 'writes subsequent changes to the new parent without a reload' do
      item_id = item.id
      cabinet.source.assign_attributes(items: [ { name: 'new' } ])
      cabinet.save!

      moved = cabinet.drawer.items.first
      moved.name = 'updated'
      moved.widgets.build(label: 'w2')
      cabinet.save!

      stored = ModifierModels::Cabinet.collection.find(_id: cabinet.id).first
      expect(stored['source']['items'].map { |doc| doc['name'] }).to eq([ 'new' ])
      expect(stored['source']['items'].first).not_to have_key('widgets')

      moved_item = stored['drawer']['items'].find { |doc| doc['_id'] == item_id }
      expect(moved_item['name']).to eq('updated')
      expect(moved_item['widgets'].map { |doc| doc['label'] }).to eq(%w[w w2])
    end

    context 'when a validation fails before saving' do
      around do |example|
        validators = ModifierModels::Item.validators.dup
        callbacks = ModifierModels::Item._validate_callbacks.to_a
        example.run
        expect(ModifierModels::Item.validators).to eq(validators)
        expect(ModifierModels::Item._validate_callbacks.to_a).to eq(callbacks)
      end

      it 'keeps the pending move and saves it after the error is fixed' do
        item_id = item.id
        cabinet.source.assign_attributes(items: [ { name: nil } ])
        invalid_item = cabinet.source.items.first
        expect(invalid_item).to receive(:valid?).at_least(:once).and_return(false)
        expect { cabinet.save! }.to raise_error(Mongoid::Errors::Validations)

        stored = ModifierModels::Cabinet.collection.find(_id: cabinet.id).first
        expect(stored['source']['items'].map { |doc| doc['name'] }).to eq([ 'old' ])
        expect(stored['source']['items'].first).not_to have_key('widgets')
        expect(stored).not_to have_key('drawer')

        cabinet.source.assign_attributes(items: [ { name: 'new' } ])
        cabinet.save!

        stored = ModifierModels::Cabinet.collection.find(_id: cabinet.id).first
        expect(stored['source']['items'].map { |doc| doc['name'] }).to eq([ 'new' ])
        moved_item = stored['drawer']['items'].find { |doc| doc['_id'] == item_id }
        expect(moved_item['widgets'].map { |doc| doc['label'] }).to eq([ 'w' ])
      end
    end
  end

  context 'when moving an item with a cached association selector' do
    it 'writes subsequent association changes to the new parent' do
      cabinet = ModifierModels::Cabinet.find(ModifierModels::Cabinet.create!.id)
      cabinet.build_source(items: [ { name: 'first' }, { name: 'old' } ])
      cabinet.save!

      item = cabinet.source.items.last
      before = [ ModifierModels::Widget.new(label: 'before') ]
      item.widgets.concat(before)
      item.assign_attributes(widgets: [ { label: 'pending' } ])
      cabinet.drawer.assign_attributes(items: [ item ])
      cabinet.source.assign_attributes(items: [ { name: 'new' } ])
      cabinet.save!

      added = ModifierModels::Widget.new(label: 'after')
      batch = [ added ]
      item.widgets.concat(batch)

      stored = ModifierModels::Cabinet.collection.find(_id: cabinet.id).first
      expect(stored.dig('source', 'items').map { |doc| doc['name'] }).to eq([ 'new' ])
      expect(stored.dig('drawer', 'items', 0, 'widgets').map { |doc| doc['label'] }).to eq(%w[pending after])
      expect(added).to be_persisted
    end

    it 'writes through a cached descendant association at the new location' do
      cabinet = ModifierModels::Cabinet.find(ModifierModels::Cabinet.create!.id)
      cabinet.build_source(items: [ { name: 'old', widgets: [ { label: 'original' } ] } ])
      cabinet.save!
      cabinet = ModifierModels::Cabinet.find(cabinet.id)

      item = cabinet.source.items.first
      widget = item.widgets.first
      before = [ ModifierModels::Part.new(code: 'before') ]
      widget.parts.concat(before)
      item.assign_attributes(widgets: [ widget, ModifierModels::Widget.new(label: 'pending') ])
      cabinet.drawer.assign_attributes(items: [ item ])
      cabinet.source.assign_attributes(items: [ { name: 'new' } ])
      cabinet.save!

      added = ModifierModels::Part.new(code: 'after')
      batch = [ added ]
      widget.parts.concat(batch)

      stored = ModifierModels::Cabinet.collection.find(_id: cabinet.id).first
      expect(stored.dig('source', 'items').map { |doc| doc['name'] }).to eq([ 'new' ])
      expect(stored.dig('drawer', 'items', 0, 'widgets', 0, 'parts').map { |doc| doc['code'] }).to eq(%w[before after])
      expect(added).to be_persisted
    end
  end
end
